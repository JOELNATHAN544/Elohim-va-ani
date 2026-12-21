import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/verse.dart';
import 'bible_db_installer.dart';

/// Read access to Bible text. UI code depends on this interface only, so the
/// data source (local SQLite today, maybe a server later) can change freely.
abstract class BibleRepository {
  /// Codes of the translations in the database, e.g. `OEB`, `KJV`.
  Future<List<String>> translations();

  Future<List<Verse>> chapter({
    required String translation,
    required int book,
    required int chapter,
  });

  Future<Verse?> verse({
    required String translation,
    required int book,
    required int chapter,
    required int verse,
  });
}

/// Bible text stored in a SQLite database bundled as an asset.
class SqliteBibleRepository implements BibleRepository {
  SqliteBibleRepository._(this._db);

  final Database _db;

  static const _assetPath = 'assets/db/bible.db';
  static const _versionAssetPath = 'assets/db/content_version.txt';
  static const _fileName = 'bible.db';

  /// Installs the bundled database if it is missing or older than the one in
  /// the app bundle (see [BibleDbInstaller]), then opens it read-only.
  ///
  /// The file lives in the app's **cache** directory, which neither Android
  /// nor iOS include in backups. That keeps the 8 MB Bible out of users' cloud
  /// backups while their own data (preferences, and later `user.db`) is backed
  /// up. If the system clears the cache the file is simply installed again
  /// from the bundled copy on the next launch.
  static Future<SqliteBibleRepository> open() async {
    final cache = await getApplicationCacheDirectory();
    final target = p.join(cache.path, _fileName);

    // Earlier builds kept the file in the databases folder, which is backed up.
    await BibleDbInstaller.deleteIfExists(
      p.join(await getDatabasesPath(), _fileName),
    );

    final bundled = BibleDbInstaller.parseBundledVersion(
      await rootBundle.loadString(_versionAssetPath),
    );
    final installed = await BibleDbInstaller.installedVersion(target);
    if (BibleDbInstaller.needsInstall(installed: installed, bundled: bundled)) {
      final data = await rootBundle.load(_assetPath);
      await BibleDbInstaller.install(
        target,
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
    }
    return openAt(target);
  }

  /// Opens an existing Bible database file read-only.
  static Future<SqliteBibleRepository> openAt(String path) async =>
      SqliteBibleRepository._(await openDatabase(path, readOnly: true));

  @override
  Future<List<String>> translations() async {
    final rows = await _db.rawQuery(
      'SELECT DISTINCT translation FROM verses ORDER BY translation',
    );
    return [for (final r in rows) r['translation']! as String];
  }

  @override
  Future<List<Verse>> chapter({
    required String translation,
    required int book,
    required int chapter,
  }) async {
    final rows = await _db.query(
      'verses',
      where: 'translation = ? AND book = ? AND chapter = ?',
      whereArgs: [translation, book, chapter],
      orderBy: 'verse',
    );
    return rows.map(Verse.fromMap).toList();
  }

  @override
  Future<Verse?> verse({
    required String translation,
    required int book,
    required int chapter,
    required int verse,
  }) async {
    final rows = await _db.query(
      'verses',
      where: 'translation = ? AND book = ? AND chapter = ? AND verse = ?',
      whereArgs: [translation, book, chapter, verse],
      limit: 1,
    );
    return rows.isEmpty ? null : Verse.fromMap(rows.first);
  }
}
