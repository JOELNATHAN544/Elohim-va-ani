import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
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
  static Future<SqliteBibleRepository> open() async {
    final dir = await getDatabasesPath();
    final target = p.join(dir, _fileName);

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
    return SqliteBibleRepository._(await openDatabase(target, readOnly: true));
  }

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
