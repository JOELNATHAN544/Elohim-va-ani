import 'dart:io';

import 'package:elohim_vaani/core/user_data/sqlite_user_data_repository.dart';
import 'package:elohim_vaani/core/user_data/user_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Runs the real repository on a real SQLite file (docs/DATA_MODEL.md).
void main() {
  late Directory dir;
  late String path;
  late SqliteUserDataRepository repo;
  var clock = DateTime.utc(2026, 1, 1);

  const john316 = (book: 43, chapter: 3, verse: 16);
  const ps23 = (book: 19, chapter: 23, verse: 1);

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('user_db_test');
    path = p.join(dir.path, 'user.db');
    clock = DateTime.utc(2026, 1, 1);
    repo = await SqliteUserDataRepository.openAt(
      path,
      now: () => clock = clock.add(const Duration(seconds: 1)),
    );
  });

  tearDown(() async {
    await repo.close();
    await dir.delete(recursive: true);
  });

  Future<List<Map<String, Object?>>> rawRows(String table) async {
    final db = await databaseFactory.openDatabase(path);
    try {
      return await db.query(table);
    } finally {
      await db.close();
    }
  }

  group('bookmarks', () {
    test('add is idempotent and lists in Bible order', () async {
      await repo.addBookmark(john316);
      await repo.addBookmark(ps23);
      await repo.addBookmark(john316);
      final list = await repo.bookmarks();
      expect(list.map((b) => b.ref), [ps23, john316]);
    });

    test(
      'delete is a tombstone: hidden from reads, kept in the file',
      () async {
        await repo.addBookmark(john316);
        final id = (await repo.bookmarks()).single.id;
        await repo.delete(UserItemKind.bookmark, id);
        expect(await repo.bookmarks(), isEmpty);
        final rows = await rawRows('bookmarks');
        expect(rows, hasLength(1));
        expect(rows.single['deleted_at'], isNotNull);
        expect(rows.single['dirty'], 1);
      },
    );

    test(
      'restore brings it back; the verse can be added again after delete',
      () async {
        await repo.addBookmark(john316);
        final id = (await repo.bookmarks()).single.id;
        await repo.delete(UserItemKind.bookmark, id);
        await repo.restore(UserItemKind.bookmark, id);
        expect((await repo.bookmarks()).single.id, id);

        await repo.delete(UserItemKind.bookmark, id);
        await repo.addBookmark(john316);
        expect(await repo.bookmarks(), hasLength(1));
        // Restoring the old one replaces the new one: still one per verse.
        await repo.restore(UserItemKind.bookmark, id);
        expect((await repo.bookmarks()).single.id, id);
      },
    );

    test('rows have a UUID id and UTC timestamps', () async {
      await repo.addBookmark(john316);
      final row = (await rawRows('bookmarks')).single;
      expect(
        row['id'],
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
      expect(row['created_at'], clock.millisecondsSinceEpoch);
      expect(row['updated_at'], clock.millisecondsSinceEpoch);
    });
  });

  group('highlights', () {
    test('a new color replaces the old one on the same verse', () async {
      await repo.setHighlight(john316, HighlightColor.yellow);
      await repo.setHighlight(john316, HighlightColor.blue);
      final list = await repo.highlights();
      expect(list, hasLength(1));
      expect(list.single.color, HighlightColor.blue);
    });

    test('delete soft-deletes', () async {
      await repo.setHighlight(john316, HighlightColor.green);
      await repo.delete(
        UserItemKind.highlight,
        (await repo.highlights()).single.id,
      );
      expect(await repo.highlights(), isEmpty);
      expect((await rawRows('highlights')).single['deleted_at'], isNotNull);
    });
  });

  group('notes', () {
    test('saving twice updates one note', () async {
      await repo.saveNote(john316, 'first');
      await repo.saveNote(john316, 'second');
      final list = await repo.notes();
      expect(list, hasLength(1));
      expect(list.single.body, 'second');
      expect(list.single.updatedAt.isAfter(list.single.createdAt), isTrue);
    });

    test('a blank body deletes the note', () async {
      await repo.saveNote(john316, 'something');
      await repo.saveNote(john316, '   ');
      expect(await repo.notes(), isEmpty);
    });

    test('the newest edited note is first', () async {
      await repo.saveNote(john316, 'a');
      await repo.saveNote(ps23, 'b');
      await repo.saveNote(john316, 'a edited');
      expect((await repo.notes()).map((n) => n.ref), [john316, ps23]);
    });
  });

  group('persistence and migrations', () {
    test('data survives closing and reopening', () async {
      await repo.addBookmark(john316);
      await repo.saveNote(ps23, 'kept');
      await repo.close();
      repo = await SqliteUserDataRepository.openAt(path);
      expect(await repo.bookmarks(), hasLength(1));
      expect((await repo.notes()).single.body, 'kept');
    });

    test('upgrading keeps data and runs every step in order', () async {
      await repo.addBookmark(john316);
      await repo.close();
      final ran = <int>[];
      repo = await SqliteUserDataRepository.openAt(
        path,
        version: SqliteUserDataRepository.schemaVersion + 2,
        upgradeSteps: {
          3: (db) async {
            ran.add(3);
            await db.execute('ALTER TABLE notes ADD COLUMN pinned INTEGER');
          },
          4: (db) async {
            ran.add(4);
            await db.execute('ALTER TABLE bookmarks ADD COLUMN color TEXT');
          },
        },
      );
      expect(ran, [3, 4]);
      expect((await repo.bookmarks()).single.ref, john316);
    });

    test('a missing step is an error, not silent data loss', () async {
      await repo.close();
      await expectLater(
        SqliteUserDataRepository.openAt(
          path,
          version: SqliteUserDataRepository.schemaVersion + 1,
          upgradeSteps: const {},
        ),
        throwsA(anything),
      );
      repo = await SqliteUserDataRepository.openAt(path);
    });

    test('the schema matches docs/DATA_MODEL.md', () async {
      final db = await databaseFactory.openDatabase(path);
      addTearDown(db.close);
      for (final table in [
        'bookmarks',
        'highlights',
        'notes',
        'phrase_highlights',
      ]) {
        final cols = [
          for (final r in await db.rawQuery('PRAGMA table_info($table)'))
            r['name'],
        ];
        expect(
          cols,
          containsAll([
            'id',
            'book',
            'chapter',
            'verse',
            'created_at',
            'updated_at',
            'deleted_at',
            'dirty',
          ]),
          reason: table,
        );
      }
    });
  });

  group('phrase highlights', () {
    Future<void> add(int start, int end, String quote, {String tr = 'BSB'}) =>
        repo.addPhraseHighlight(
          john316,
          translation: tr,
          start: start,
          end: end,
          quote: quote,
          color: HighlightColor.green,
        );

    test('are saved with their translation, range and words', () async {
      await add(4, 7, 'God');
      final p = (await repo.phraseHighlights()).single;
      expect(p.ref, john316);
      expect((p.translation, p.start, p.end, p.quote), ('BSB', 4, 7, 'God'));
      expect(p.color, HighlightColor.green);
    });

    test('a verse can hold several, in different translations too', () async {
      await add(0, 3, 'For');
      await add(8, 12, 'loved');
      await add(0, 3, 'Car', tr: 'LSG');
      expect(await repo.phraseHighlights(), hasLength(3));
    });

    test(
      'an overlapping one replaces the earlier, other translations stay',
      () async {
        await add(0, 10, 'For God so');
        await add(0, 3, 'Car', tr: 'LSG');
        await add(5, 15, 'od so loved');
        final all = await repo.phraseHighlights();
        expect(all.map((p) => p.quote), containsAll(['od so loved', 'Car']));
        expect(all, hasLength(2));
      },
    );

    test('empty or backwards ranges are ignored', () async {
      await add(5, 5, 'x');
      await add(7, 3, 'x');
      await add(0, 3, '');
      expect(await repo.phraseHighlights(), isEmpty);
    });

    test('delete and undo bring back only that phrase', () async {
      await add(0, 3, 'For');
      await add(8, 12, 'loved');
      final first = (await repo.phraseHighlights()).first;
      await repo.delete(UserItemKind.phrase, first.id);
      expect(await repo.phraseHighlights(), hasLength(1));
      await repo.restore(UserItemKind.phrase, first.id);
      expect(await repo.phraseHighlights(), hasLength(2));
    });

    test(
      'a database made before they existed is upgraded and keeps its data',
      () async {
        await repo.addBookmark(john316);
        await repo.close();
        final db = await databaseFactory.openDatabase(path);
        await db.execute('DROP TABLE phrase_highlights');
        await db.setVersion(1);
        await db.close();
        repo = await SqliteUserDataRepository.openAt(path);
        expect(await repo.bookmarks(), hasLength(1));
        await add(0, 3, 'For');
        expect(await repo.phraseHighlights(), hasLength(1));
      },
    );
  });
}
