import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'user_data.dart';

/// A step that upgrades `user.db` to the version it is keyed under.
typedef Migration = Future<void> Function(DatabaseExecutor db);

/// `user.db`: bookmarks, highlights and notes (docs/DATA_MODEL.md).
///
/// Every row has a UUID, timestamps, a `deleted_at` tombstone and a `dirty`
/// flag, so Phase 4 sync needs no data migration.
class SqliteUserDataRepository implements UserDataRepository {
  SqliteUserDataRepository._(this._db, this._now);

  final Database _db;
  final DateTime Function() _now;

  static const _fileName = 'user.db';

  /// Current schema version. Add a step to [migrations] when this grows.
  static const schemaVersion = 2;

  /// Upgrade steps keyed by the version they produce. Version 1 is created
  /// directly, so this is empty until the first schema change.
  static const Map<int, Migration> migrations = {2: _createV2};

  /// Opens (creating on first run) `user.db` in the app support directory,
  /// which iOS and Android include in backups.
  static Future<SqliteUserDataRepository> open() async {
    final dir = await getApplicationSupportDirectory();
    return openAt(p.join(dir.path, _fileName));
  }

  /// Opens a database at [path] (tests pass [inMemoryDatabasePath]).
  /// [upgradeSteps] and [version] exist so a test can exercise the upgrade
  /// path; the app uses the defaults.
  static Future<SqliteUserDataRepository> openAt(
    String path, {
    DateTime Function()? now,
    int version = schemaVersion,
    Map<int, Migration> upgradeSteps = migrations,
  }) async {
    final db = await openDatabase(
      path,
      version: version,
      onCreate: (db, _) async {
        await _createV1(db);
        await _createV2(db);
      },
      onUpgrade: (db, from, to) => migrate(db, from, to, upgradeSteps),
    );
    return SqliteUserDataRepository._(db, now ?? DateTime.now);
  }

  /// Runs every step after [from] up to and including [to], in order.
  static Future<void> migrate(
    DatabaseExecutor db,
    int from,
    int to,
    Map<int, Migration> steps,
  ) async {
    for (var v = from + 1; v <= to; v++) {
      final step = steps[v];
      if (step == null) {
        throw StateError('No migration to user.db version $v');
      }
      await step(db);
    }
  }

  static const _common = '''
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL,
    deleted_at INTEGER,
    dirty INTEGER NOT NULL DEFAULT 1''';

  static Future<void> _createV1(Database db) async {
    await db.execute('''
      CREATE TABLE bookmarks (
        id TEXT PRIMARY KEY,
        book INTEGER NOT NULL, chapter INTEGER NOT NULL, verse INTEGER NOT NULL,
        label TEXT,
        $_common)''');
    await db.execute('''
      CREATE TABLE highlights (
        id TEXT PRIMARY KEY,
        book INTEGER NOT NULL, chapter INTEGER NOT NULL, verse INTEGER NOT NULL,
        color TEXT NOT NULL,
        $_common)''');
    await db.execute('''
      CREATE TABLE notes (
        id TEXT PRIMARY KEY,
        book INTEGER NOT NULL, chapter INTEGER NOT NULL, verse INTEGER NOT NULL,
        body TEXT NOT NULL,
        $_common)''');
  }

  /// Version 2: highlights of a phrase inside a verse.
  static Future<void> _createV2(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE phrase_highlights (
        id TEXT PRIMARY KEY,
        book INTEGER NOT NULL, chapter INTEGER NOT NULL, verse INTEGER NOT NULL,
        translation TEXT NOT NULL,
        start_char INTEGER NOT NULL, end_char INTEGER NOT NULL,
        quote TEXT NOT NULL,
        color TEXT NOT NULL,
        $_common)''');
  }

  static String _table(UserItemKind kind) => switch (kind) {
    UserItemKind.bookmark => 'bookmarks',
    UserItemKind.highlight => 'highlights',
    UserItemKind.note => 'notes',
    UserItemKind.phrase => 'phrase_highlights',
  };

  int get _ms => _now().toUtc().millisecondsSinceEpoch;

  static DateTime _time(Object? ms) =>
      DateTime.fromMillisecondsSinceEpoch(ms as int, isUtc: true).toLocal();

  static final _random = Random.secure();

  /// A random (version 4) UUID.
  static String newId() {
    final b = List<int>.generate(16, (_) => _random.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    String hex(int from, int to) =>
        [for (var i = from; i < to; i++) b[i].toRadixString(16).padLeft(2, '0')]
            .join();
    return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
  }

  static const _live = 'deleted_at IS NULL';
  static const _atVerse = 'book = ? AND chapter = ? AND verse = ?';
  List<Object?> _args(VerseRef r) => [r.book, r.chapter, r.verse];

  /// Tombstones live rows of [table] on a verse, except the row [keepId].
  Future<void> _clearVerse(
    DatabaseExecutor db,
    String table,
    VerseRef r, {
    String? keepId,
  }) {
    return db.rawUpdate(
      'UPDATE $table SET deleted_at = ?, updated_at = ?, dirty = 1 '
      'WHERE $_live AND $_atVerse ${keepId == null ? '' : 'AND id != ?'}',
      [_ms, _ms, ..._args(r), ?keepId],
    );
  }

  @override
  Future<List<Bookmark>> bookmarks() async {
    final rows = await _db.query(
      'bookmarks',
      where: _live,
      orderBy: 'book, chapter, verse',
    );
    return [
      for (final r in rows)
        Bookmark(
          id: r['id'] as String,
          book: r['book'] as int,
          chapter: r['chapter'] as int,
          verse: r['verse'] as int,
          createdAt: _time(r['created_at']),
        ),
    ];
  }

  @override
  Future<void> addBookmark(VerseRef ref) async {
    await _db.transaction((txn) async {
      final existing = await txn.query(
        'bookmarks',
        where: '$_live AND $_atVerse',
        whereArgs: _args(ref),
        limit: 1,
      );
      if (existing.isNotEmpty) return;
      final now = _ms;
      await txn.insert('bookmarks', {
        'id': newId(),
        'book': ref.book,
        'chapter': ref.chapter,
        'verse': ref.verse,
        'created_at': now,
        'updated_at': now,
        'dirty': 1,
      });
    });
  }

  @override
  Future<List<Highlight>> highlights() async {
    final rows = await _db.query(
      'highlights',
      where: _live,
      orderBy: 'book, chapter, verse',
    );
    return [
      for (final r in rows)
        Highlight(
          id: r['id'] as String,
          book: r['book'] as int,
          chapter: r['chapter'] as int,
          verse: r['verse'] as int,
          color: HighlightColor.values.firstWhere(
            (c) => c.name == r['color'],
            orElse: () => HighlightColor.yellow,
          ),
          createdAt: _time(r['created_at']),
        ),
    ];
  }

  @override
  Future<void> setHighlight(VerseRef ref, HighlightColor color) async {
    await _db.transaction((txn) async {
      final existing = await txn.query(
        'highlights',
        where: '$_live AND $_atVerse',
        whereArgs: _args(ref),
        limit: 1,
      );
      if (existing.isNotEmpty) {
        await txn.update(
          'highlights',
          {'color': color.name, 'updated_at': _ms, 'dirty': 1},
          where: 'id = ?',
          whereArgs: [existing.first['id']],
        );
        return;
      }
      final now = _ms;
      await txn.insert('highlights', {
        'id': newId(),
        'book': ref.book,
        'chapter': ref.chapter,
        'verse': ref.verse,
        'color': color.name,
        'created_at': now,
        'updated_at': now,
        'dirty': 1,
      });
    });
  }

  @override
  Future<List<PhraseHighlight>> phraseHighlights() async {
    final rows = await _db.query(
      'phrase_highlights',
      where: _live,
      orderBy: 'book, chapter, verse, start_char',
    );
    return [
      for (final r in rows)
        PhraseHighlight(
          id: r['id'] as String,
          book: r['book'] as int,
          chapter: r['chapter'] as int,
          verse: r['verse'] as int,
          translation: r['translation'] as String,
          start: r['start_char'] as int,
          end: r['end_char'] as int,
          quote: r['quote'] as String,
          color: HighlightColor.values.firstWhere(
            (c) => c.name == r['color'],
            orElse: () => HighlightColor.yellow,
          ),
          createdAt: _time(r['created_at']),
        ),
    ];
  }

  @override
  Future<void> addPhraseHighlight(
    VerseRef ref, {
    required String translation,
    required int start,
    required int end,
    required String quote,
    required HighlightColor color,
  }) async {
    if (start < 0 || end <= start || quote.isEmpty) return;
    await _db.transaction((txn) async {
      final now = _ms;
      // Replace phrases of the same translation that overlap this range.
      await txn.rawUpdate(
        'UPDATE phrase_highlights SET deleted_at = ?, updated_at = ?, dirty = 1 '
        'WHERE $_live AND $_atVerse AND translation = ? AND start_char < ? AND end_char > ?',
        [now, now, ..._args(ref), translation, end, start],
      );
      await txn.insert('phrase_highlights', {
        'id': newId(),
        'book': ref.book,
        'chapter': ref.chapter,
        'verse': ref.verse,
        'translation': translation,
        'start_char': start,
        'end_char': end,
        'quote': quote,
        'color': color.name,
        'created_at': now,
        'updated_at': now,
        'dirty': 1,
      });
    });
  }

  @override
  Future<List<Note>> notes() async {
    final rows = await _db.query(
      'notes',
      where: _live,
      orderBy: 'updated_at DESC',
    );
    return [
      for (final r in rows)
        Note(
          id: r['id'] as String,
          book: r['book'] as int,
          chapter: r['chapter'] as int,
          verse: r['verse'] as int,
          body: r['body'] as String,
          createdAt: _time(r['created_at']),
          updatedAt: _time(r['updated_at']),
        ),
    ];
  }

  @override
  Future<void> saveNote(VerseRef ref, String body) async {
    final text = body.trim();
    await _db.transaction((txn) async {
      final existing = await txn.query(
        'notes',
        where: '$_live AND $_atVerse',
        whereArgs: _args(ref),
        limit: 1,
      );
      if (text.isEmpty) {
        await _clearVerse(txn, 'notes', ref);
        return;
      }
      if (existing.isNotEmpty) {
        await txn.update(
          'notes',
          {'body': body, 'updated_at': _ms, 'dirty': 1},
          where: 'id = ?',
          whereArgs: [existing.first['id']],
        );
        return;
      }
      final now = _ms;
      await txn.insert('notes', {
        'id': newId(),
        'book': ref.book,
        'chapter': ref.chapter,
        'verse': ref.verse,
        'body': body,
        'created_at': now,
        'updated_at': now,
        'dirty': 1,
      });
    });
  }

  @override
  Future<void> delete(UserItemKind kind, String id) async {
    await _db.update(
      _table(kind),
      {'deleted_at': _ms, 'updated_at': _ms, 'dirty': 1},
      where: 'id = ? AND $_live',
      whereArgs: [id],
    );
  }

  @override
  Future<void> restore(UserItemKind kind, String id) async {
    final table = _table(kind);
    await _db.transaction((txn) async {
      final rows = await txn.query(
        table,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final r = rows.first;
      final ref = (
        book: r['book'] as int,
        chapter: r['chapter'] as int,
        verse: r['verse'] as int,
      );
      // A verse may hold several phrases, so bringing one back replaces none.
      if (kind != UserItemKind.phrase) {
        await _clearVerse(txn, table, ref, keepId: id);
      }
      await txn.update(
        table,
        {'deleted_at': null, 'updated_at': _ms, 'dirty': 1},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  @override
  Future<void> close() => _db.close();
}
