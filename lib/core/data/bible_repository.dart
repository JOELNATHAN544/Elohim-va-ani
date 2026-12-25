import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/verse.dart';
import 'bible_db_installer.dart';
import 'search.dart';

/// Read access to Bible text. UI code depends on this interface only, so the
/// data source (local SQLite today, maybe a server later) can change freely.
abstract class BibleRepository {
  /// Codes of the translations in the database, e.g. `BSB`, `KJV`.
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

  /// Verses of [translation] that contain the words in [query] (see
  /// [ftsQueryFor]), in Bible order, at most [limit]. Matching ignores case
  /// and accents.
  Future<List<SearchHit>> search({
    required String query,
    required String translation,
    SearchScope scope = SearchScope.all,
    int limit = 200,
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
      // Verses a translation leaves out are stored with empty text. Skip them,
      // so the reader shows its "not in this translation" note instead of a
      // blank verse.
      where: "translation = ? AND book = ? AND chapter = ? AND text <> ''",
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
      where: "translation = ? AND book = ? AND chapter = ? AND verse = ? AND text <> ''",
      whereArgs: [translation, book, chapter, verse],
      limit: 1,
    );
    return rows.isEmpty ? null : Verse.fromMap(rows.first);
  }

  /// Whether the last [search] used the FTS index (false: the slower
  /// fallback ran). Exposed for tests and diagnostics.
  bool lastSearchUsedIndex = true;

  @override
  Future<List<SearchHit>> search({
    required String query,
    required String translation,
    SearchScope scope = SearchScope.all,
    int limit = 200,
  }) async {
    final match = ftsQueryFor(query);
    if (match == null) return const [];
    List<Map<String, Object?>> rows;
    try {
      rows = await _db.rawQuery(
        'SELECT v.translation, v.book, v.chapter, v.verse, v.text '
        // CROSS JOIN keeps the order: search the index first, then look up the
        // matching verses. With a plain JOIN SQLite may scan every verse of the
        // translation and probe the index for each, which takes seconds.
        'FROM verses_fts f CROSS JOIN verses v ON v.rowid = f.rowid '
        'WHERE verses_fts MATCH ? AND v.translation = ? '
        'AND v.book BETWEEN ? AND ? '
        'ORDER BY v.book, v.chapter, v.verse LIMIT ?',
        [match, translation, scope.firstBook, scope.lastBook, limit],
      );
      lastSearchUsedIndex = true;
    } on DatabaseException {
      // The index is missing, or this SQLite build has no FTS4: slower, and
      // case-insensitive but not accent-insensitive.
      lastSearchUsedIndex = false;
      rows = await _searchWithoutIndex(query, translation, scope, limit);
    }
    return [
      for (final r in rows)
        SearchHit(
          translation: r['translation']! as String,
          book: r['book']! as int,
          chapter: r['chapter']! as int,
          verse: r['verse']! as int,
          text: cleanVerseText(r['text']! as String),
        ),
    ];
  }

  Future<List<Map<String, Object?>>> _searchWithoutIndex(
    String query,
    String translation,
    SearchScope scope,
    int limit,
  ) async {
    final words = searchWords(query);
    final trimmed = query.trim();
    final phrase =
        trimmed.length > 1 && trimmed.startsWith('"') && trimmed.endsWith('"');
    final rows = await _db.rawQuery(
      'SELECT translation, book, chapter, verse, text FROM verses '
      'WHERE translation = ? AND book BETWEEN ? AND ? '
      '${[for (final _ in words) 'AND text LIKE ?'].join(' ')} '
      'ORDER BY book, chapter, verse'
      // A phrase is checked in Dart afterwards, so it cannot be limited here.
      '${phrase ? '' : ' LIMIT ?'}',
      [
        translation,
        scope.firstBook,
        scope.lastBook,
        // Words contain only letters and digits, so no LIKE wildcards.
        for (final w in words) '%$w%',
        if (!phrase) limit,
      ],
    );
    if (!phrase) return rows;
    return rows
        .where((r) => containsPhrase(r['text']! as String, words))
        .take(limit)
        .toList();
  }
}
