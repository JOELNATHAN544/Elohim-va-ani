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
        version: 3,
        upgradeSteps: {
          2: (db) async {
            ran.add(2);
            await db.execute('ALTER TABLE notes ADD COLUMN pinned INTEGER');
          },
          3: (db) async {
            ran.add(3);
            await db.execute('ALTER TABLE bookmarks ADD COLUMN color TEXT');
          },
        },
      );
      expect(ran, [2, 3]);
      expect((await repo.bookmarks()).single.ref, john316);
    });

    test('a missing step is an error, not silent data loss', () async {
      await repo.close();
      await expectLater(
        SqliteUserDataRepository.openAt(
          path,
          version: 2,
          upgradeSteps: const {},
        ),
        throwsA(anything),
      );
      repo = await SqliteUserDataRepository.openAt(path);
    });

    test('the schema matches docs/DATA_MODEL.md', () async {
      final db = await databaseFactory.openDatabase(path);
      addTearDown(db.close);
      for (final table in ['bookmarks', 'highlights', 'notes']) {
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
}
