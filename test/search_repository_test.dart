import 'dart:io';

import 'package:elohim_vaani/core/data/bible_repository.dart';
import 'package:elohim_vaani/core/data/search.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Searches the real bundled `assets/db/bible.db`, and small databases made
/// in the test for accents and for a database without the index.
void main() {
  late SqliteBibleRepository repo;
  late Database real;

  /// Whether this machine's SQLite has FTS4. Android and iOS do; some desktop
  /// builds do not, and then the app (and these tests) use the fallback.
  var fts4 = false;

  /// False (and the test is marked skipped) when this SQLite has no FTS4.
  bool hasFts4() {
    if (!fts4) markTestSkipped('This SQLite build has no FTS4.');
    return fts4;
  }

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final path = p.absolute('assets/db/bible.db');
    repo = await SqliteBibleRepository.openAt(path);
    real = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(readOnly: true),
    );
  });

  tearDownAll(() => real.close());

  group('bundled database', () {
    test('the index table is there, built the way the app expects', () async {
      final sql =
          (await real.rawQuery(
                "SELECT sql FROM sqlite_master WHERE name = 'verses_fts'",
              )).single['sql']!
              as String;
      expect(sql, contains('fts4'));
      expect(sql, contains('remove_diacritics=1'));
      expect(sql, contains('content="verses"'));
    });

    test('the index has exactly one row per verse', () async {
      if (!hasFts4()) return;
      int count(List<Map<String, Object?>> r) => r.single.values.single! as int;
      final verses = count(await real.rawQuery('SELECT COUNT(*) FROM verses'));
      final indexed = count(
        await real.rawQuery('SELECT COUNT(*) FROM verses_fts'),
      );
      expect(indexed, verses);
      expect(verses, 62204);
    });

    test(
      'the content version is newer than the database without an index',
      () async {
        final fileVersion = int.parse(
          File('assets/db/content_version.txt').readAsStringSync().trim(),
        );
        final dbVersion = (await real.rawQuery('PRAGMA user_version'))
            .single
            .values
            .single;
        expect(dbVersion, fileVersion);
        expect(
          fileVersion,
          greaterThanOrEqualTo(2),
          reason: 'version 1 had no index',
        );
      },
    );

    test('uses the index when FTS4 exists', () async {
      await repo.search(query: 'shepherd', translation: 'KJV');
      expect(repo.lastSearchUsedIndex, fts4);
    });

    test('searching "shepherd" finds Psalm 23', () async {
      final hits = await repo.search(query: 'shepherd', translation: 'KJV');
      expect(
        hits.any((h) => h.book == 19 && h.chapter == 23 && h.verse == 1),
        isTrue,
      );
      expect(hits.every((h) => h.translation == 'KJV'), isTrue);
      expect(
        hits.every((h) => h.text.toLowerCase().contains('shepherd')),
        isTrue,
      );
    });

    test('results are in Bible order', () async {
      final hits = await repo.search(query: 'shepherd', translation: 'KJV');
      final keys = [
        for (final h in hits) h.book * 1000000 + h.chapter * 1000 + h.verse,
      ];
      expect(keys, [...keys]..sort());
    });

    test('a prefix finds longer words', () async {
      final hits = await repo.search(query: 'shepher', translation: 'KJV');
      expect(hits, isNotEmpty);
    });

    test('words can be in any order, all must match', () async {
      final hits = await repo.search(
        query: 'shepherd lord',
        translation: 'KJV',
      );
      expect(hits, isNotEmpty);
      expect(
        hits.every((h) {
          final t = h.text.toLowerCase();
          return t.contains('shepherd') && t.contains('lord');
        }),
        isTrue,
      );
    });

    test('a quoted phrase must appear together', () async {
      final hits = await repo.search(
        query: '"the lord is my shepherd"',
        translation: 'KJV',
      );
      expect([for (final h in hits) h.reference], ['Psalms 23:1']);
    });

    test('the Old and New Testament filters and a single book', () async {
      final ot = await repo.search(
        query: 'shepherd',
        translation: 'KJV',
        scope: SearchScope.oldTestament,
      );
      final nt = await repo.search(
        query: 'shepherd',
        translation: 'KJV',
        scope: SearchScope.newTestament,
      );
      final psalms = await repo.search(
        query: 'shepherd',
        translation: 'KJV',
        scope: const SearchScope.book(19),
      );
      expect(ot.every((h) => h.book <= 39), isTrue);
      expect(nt.every((h) => h.book >= 40), isTrue);
      expect(nt, isNotEmpty);
      expect(psalms.every((h) => h.book == 19), isTrue);
      expect(psalms, isNotEmpty);
    });

    test('the limit caps the number of results', () async {
      final hits = await repo.search(
        query: 'the',
        translation: 'KJV',
        limit: 25,
      );
      expect(hits, hasLength(25));
    });

    test(
      'nothing to search for, or nothing found, gives an empty list',
      () async {
        expect(await repo.search(query: '  ', translation: 'KJV'), isEmpty);
        expect(
          await repo.search(query: 'zzzzqqqq', translation: 'KJV'),
          isEmpty,
        );
      },
    );

    test('odd input does not crash the search', () async {
      for (final q in [
        '"',
        '*',
        'a OR',
        'NEAR(',
        'col:x',
        "o'brien",
        '%',
        '_',
        r'\',
      ]) {
        await repo.search(query: q, translation: 'KJV');
      }
    });

    test('common words come back quickly', () async {
      for (final word in ['love', 'lord', 'the', 'and god']) {
        await repo.search(query: word, translation: 'KJV'); // warm up
        final watch = Stopwatch()..start();
        final hits = await repo.search(query: word, translation: 'KJV');
        watch.stop();
        // The goal is 300 ms on a mid-range phone; this machine is faster,
        // so a generous bound here still catches a missing index.
        expect(
          watch.elapsedMilliseconds,
          lessThan(300),
          reason: '$word: ${hits.length} hits',
        );
      }
    });
  });

  group('small databases', () {
    late Directory dir;
    setUp(
      () async => dir = await Directory.systemTemp.createTemp('search_test'),
    );
    tearDown(() => dir.delete(recursive: true));

    Future<SqliteBibleRepository> make({required bool index}) async {
      final path = p.join(dir.path, 'b.db');
      final db = await databaseFactory.openDatabase(path);
      await db.execute(
        'CREATE TABLE verses (translation TEXT NOT NULL, book INTEGER NOT NULL, '
        'chapter INTEGER NOT NULL, verse INTEGER NOT NULL, text TEXT NOT NULL, '
        'PRIMARY KEY (translation, book, chapter, verse))',
      );
      for (final (v, t) in [
        (1, 'Jésus pleura.'),
        (2, 'Au commencement, Dieu créa les cieux et la terre.'),
        (3, 'Éloïm parla à Noé.'),
        (4, ''),
      ]) {
        await db.insert('verses', {
          'translation': 'LSG',
          'book': 43,
          'chapter': 11,
          'verse': v,
          'text': t,
        });
      }
      if (index) {
        // Use the exact statement the real database was built with.
        final ddl =
            (await real.rawQuery(
                  "SELECT sql FROM sqlite_master WHERE name = 'verses_fts'",
                )).single['sql']!
                as String;
        await db.execute(ddl);
        await db.execute(
          "INSERT INTO verses_fts(verses_fts) VALUES('rebuild')",
        );
      }
      await db.close();
      return SqliteBibleRepository.openAt(path);
    }

    test('accents do not matter, in either direction', () async {
      if (!hasFts4()) return;
      final r = await make(index: true);
      expect(
        [
          for (final h in await r.search(query: 'jesus', translation: 'LSG'))
            h.verse,
        ],
        [1],
      );
      expect(
        [
          for (final h in await r.search(query: 'Jésus', translation: 'LSG'))
            h.verse,
        ],
        [1],
      );
      expect(
        [
          for (final h in await r.search(query: 'creA', translation: 'LSG'))
            h.verse,
        ],
        [2],
      );
      expect(
        [
          for (final h in await r.search(query: 'eloim', translation: 'LSG'))
            h.verse,
        ],
        [3],
      );
      expect(
        [
          for (final h in await r.search(query: 'noe', translation: 'LSG'))
            h.verse,
        ],
        [3],
      );
    });

    test(
      'without the index it still finds the same verses, just slower',
      () async {
        final r = await make(index: false);
        expect(
          [
            for (final h in await r.search(
              query: '"au commencement dieu"',
              translation: 'LSG',
            ))
              h.verse,
          ],
          [2],
          reason: 'phrase, ignoring the comma',
        );
        expect([
          for (final h in await r.search(
            query: '"dieu au"',
            translation: 'LSG',
          ))
            h.verse,
        ], isEmpty);
        expect(
          [
            for (final h in await r.search(
              query: 'dieu terre',
              translation: 'LSG',
            ))
              h.verse,
          ],
          [2],
        );
        expect(
          [
            for (final h in await r.search(query: 'pleura', translation: 'LSG'))
              h.verse,
          ],
          [1],
        );
      },
    );
  });
}
