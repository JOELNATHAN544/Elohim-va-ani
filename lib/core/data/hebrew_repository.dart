import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/hebrew_word.dart';
import 'bible_db_installer.dart';

/// Word-by-word data for the Hebrew text: each word's lemma, Strong's number
/// and grammar, and Strong's dictionary.
abstract class HebrewRepository {
  /// The words of a verse, in reading order.
  Future<List<HebrewWord>> words({
    required int book,
    required int chapter,
    required int verse,
  });

  Future<LexiconEntry?> lexicon(String strongs);

  /// How many words in the Old Testament carry [strongs].
  Future<int> countOccurrences(String strongs);

  /// The first verses (in Bible order) where [strongs] occurs, each once.
  Future<List<HebrewOccurrence>> occurrences(String strongs, {int limit = 30});
}

/// [HebrewRepository] on the bundled `hebrew.db`, installed like `bible.db`
/// (see [BibleDbInstaller]) into the cache folder, which is not backed up.
class SqliteHebrewRepository implements HebrewRepository {
  SqliteHebrewRepository._(this._db);

  final Database _db;

  static const _assetPath = 'assets/db/hebrew.db';
  static const _versionAssetPath = 'assets/db/hebrew_version.txt';
  static const _fileName = 'hebrew.db';

  static Future<SqliteHebrewRepository> open() async {
    final cache = await getApplicationCacheDirectory();
    final target = p.join(cache.path, _fileName);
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

  static Future<SqliteHebrewRepository> openAt(String path) async =>
      SqliteHebrewRepository._(await openDatabase(path, readOnly: true));

  @override
  Future<List<HebrewWord>> words({
    required int book,
    required int chapter,
    required int verse,
  }) async {
    final rows = await _db.query(
      'words',
      where: 'book = ? AND chapter = ? AND verse = ?',
      whereArgs: [book, chapter, verse],
      orderBy: 'position',
    );
    return rows.map(HebrewWord.fromMap).toList();
  }

  @override
  Future<LexiconEntry?> lexicon(String strongs) async {
    final rows = await _db.query(
      'lexicon',
      where: 'strongs = ?',
      whereArgs: [strongs],
      limit: 1,
    );
    return rows.isEmpty ? null : LexiconEntry.fromMap(rows.first);
  }

  @override
  Future<int> countOccurrences(String strongs) async =>
      Sqflite.firstIntValue(
        await _db.rawQuery('SELECT COUNT(*) FROM words WHERE strongs = ?', [
          strongs,
        ]),
      ) ??
      0;

  @override
  Future<List<HebrewOccurrence>> occurrences(
    String strongs, {
    int limit = 30,
  }) async {
    final rows = await _db.rawQuery(
      'SELECT DISTINCT book, chapter, verse FROM words WHERE strongs = ? '
      'ORDER BY book, chapter, verse LIMIT ?',
      [strongs, limit],
    );
    return [
      for (final r in rows)
        (
          book: r['book']! as int,
          chapter: r['chapter']! as int,
          verse: r['verse']! as int,
        ),
    ];
  }
}
