import 'package:elohim_vaani/core/data/languages.dart';
import 'package:elohim_vaani/features/daily_verse/daily_verse.dart';
import 'package:elohim_vaani/features/daily_verse/verse_list.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('there is at least a year of verses', () {
    expect(dailyReferences.length, greaterThanOrEqualTo(365));
  });

  test('no reference appears twice', () {
    final labels = dailyReferences.map((r) => r.label).toList();
    expect(labels.toSet().length, labels.length);
  });

  test('each reference is a valid run of at most four verses', () {
    for (final r in dailyReferences) {
      expect(r.book, inInclusiveRange(1, 66), reason: r.label);
      expect(r.firstVerse, greaterThanOrEqualTo(1), reason: r.label);
      expect(r.lastVerse, greaterThanOrEqualTo(r.firstVerse), reason: r.label);
      expect(r.lastVerse - r.firstVerse, lessThanOrEqualTo(3), reason: r.label);
    }
  });

  test('both testaments are well represented', () {
    final ot = dailyReferences.where((r) => r.book <= 39).length;
    final nt = dailyReferences.length - ot;
    expect(ot, greaterThan(100));
    expect(nt, greaterThan(100));
  });

  test('labels read naturally', () {
    expect(const DailyReference(43, 3, 16).label, 'John 3:16');
    expect(const DailyReference(19, 23, 1, 3).label, 'Psalms 23:1-3');
    expect(const DailyReference(65, 1, 24, 25).label, 'Jude 1:24-25');
  });

  test('every reference exists in every bundled translation', () async {
    sqfliteFfiInit();
    final db = await databaseFactoryFfi.openDatabase(
      p.absolute('assets/db/bible.db'),
      options: OpenDatabaseOptions(readOnly: true),
    );
    addTearDown(db.close);
    final translations = [
      for (final r in await db.rawQuery(
        'SELECT DISTINCT translation FROM verses',
      ))
        r['translation']! as String,
    ];
    expect(translations, containsAll(['BSB', 'BBE', 'KJV', 'NHEB', 'OEB']));

    for (final r in dailyReferences) {
      for (final tr in translations) {
        // The Hebrew text has the Old Testament only and numbers some verses
        // differently; the verse of the day uses another text for it.
        if (hebrewTranslations.contains(tr)) continue;
        // OEB has no Old Testament text in its source, so it is only checked
        // for the verses it has (see decision 22).
        final withText = tr == 'OEB' ? '' : "AND text <> '' ";
        final rows = await db.rawQuery(
          'SELECT COUNT(*) AS n FROM verses WHERE translation = ? AND book = ? '
          '${withText}AND chapter = ? AND verse BETWEEN ? AND ?',
          [tr, r.book, r.chapter, r.firstVerse, r.lastVerse],
        );
        expect(
          rows.first['n'],
          r.lastVerse - r.firstVerse + 1,
          reason: '${r.label} in $tr',
        );
      }
    }
  });

  group('referenceForDate', () {
    test('is deterministic', () {
      expect(
        referenceForDate(DateTime(2027, 3, 4)),
        referenceForDate(DateTime(2027, 3, 4)),
      );
    });

    test(
      'ignores the time of day, so it changes exactly at local midnight',
      () {
        final morning = referenceForDate(DateTime(2027, 6, 15, 0, 0, 1));
        final night = referenceForDate(DateTime(2027, 6, 15, 23, 59, 59));
        expect(morning, night);
        expect(referenceForDate(DateTime(2027, 6, 16, 0, 0, 0)), isNot(night));
      },
    );

    test('pinned dates give these exact references', () {
      // If this fails, the list changed and most dates now get another verse.
      // That is allowed in a release: update these values on purpose.
      expect(referenceForDate(DateTime(1970, 1, 1)), dailyReferences.first);
      expect(referenceForDate(DateTime(2026, 12, 21)).label, 'Isaiah 53:5');
      expect(referenceForDate(DateTime(2027, 6, 15)).label, 'James 1:5');
    });

    test('consecutive days give consecutive entries and wrap around', () {
      final start = DateTime(2027, 1, 1);
      final first = dailyReferences.indexOf(referenceForDate(start));
      for (var i = 0; i < dailyReferences.length + 5; i++) {
        final day = DateTime(start.year, start.month, start.day + i);
        expect(
          referenceForDate(day),
          dailyReferences[(first + i) % dailyReferences.length],
        );
      }
    });

    test(
      'the same calendar date gives the same verse in UTC and local time',
      () {
        expect(
          referenceForDate(DateTime.utc(2027, 9, 9, 23)),
          referenceForDate(DateTime(2027, 9, 9, 1)),
        );
      },
    );

    test('a year does not repeat a verse', () {
      final seen = <String>{};
      for (var i = 0; i < 365; i++) {
        seen.add(referenceForDate(DateTime(2027, 1, 1 + i)).label);
      }
      expect(seen.length, 365);
    });
  });
}
