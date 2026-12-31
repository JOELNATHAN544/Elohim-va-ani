import 'package:elohim_vaani/app/router.dart';
import 'package:elohim_vaani/core/data/books.dart';
import 'package:elohim_vaani/core/data/chapter_navigation.dart';
import 'package:elohim_vaani/core/data/languages.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/fake_bible_repository.dart';
import 'helpers/pump_app.dart';

void main() {
  group('Hebrew data', () {
    test('WLC is a Hebrew, right-to-left text', () {
      expect(languageOf('WLC'), BibleLanguage.he);
      expect(BibleLanguage.he.rightToLeft, isTrue);
      expect(BibleLanguage.en.rightToLeft, isFalse);
      expect(BibleLanguage.menuLanguages, isNot(contains(BibleLanguage.he)));
    });

    test('the 39 book names and chapter counts line up with the books', () {
      expect(hebrewBookNames, hasLength(39));
      expect(hebrewChapterCounts, hasLength(39));
      expect(bookName(1, BibleLanguage.he), 'בראשית');
      expect(bookName(40, BibleLanguage.he), bookName(40));
    });

    test('Joel and Malachi are numbered as the Hebrew Bible numbers them', () {
      expect(chaptersIn(29, BibleLanguage.he), 4);
      expect(chaptersIn(29), 3);
      expect(chaptersIn(39, BibleLanguage.he), 3);
      expect(chaptersIn(39), 4);
      expect(maxChapters(29), 4);
      expect(maxChapters(39), 4);
      expect(maxChapters(1), 50);
    });

    test('chapter navigation follows the language', () {
      // Hebrew stops at the end of the Old Testament; English goes on.
      expect(nextChapter(39, 3, BibleLanguage.he), isNull);
      expect(nextChapter(38, 14, BibleLanguage.he), (book: 39, chapter: 1));
      expect(nextChapter(39, 4), (book: 40, chapter: 1));
      expect(nextChapter(39, 3), (book: 39, chapter: 4));
      expect(previousChapter(30, 1, BibleLanguage.he), (book: 29, chapter: 4));
      expect(previousChapter(30, 1), (book: 29, chapter: 3));
    });

    test('text in Hebrew letters is told apart from other text', () {
      expect(startsWithHebrew('בְּרֵאשִׁ֖ית'), isTrue);
      expect(startsWithHebrew('In the beginning'), isFalse);
      expect(startsWithHebrew('1 בראשית'), isTrue);
      expect(startsWithHebrew(''), isFalse);
    });

    test('Hebrew is never used for the verse of the day', () {
      expect(translationOrFallback('WLC', 'BSB'), 'BSB');
      expect(translationOrFallback('KJV', 'BSB'), 'KJV');
    });

    test('the bundled Hebrew text is complete and unchanged', () async {
      sqfliteFfiInit();
      final db = await databaseFactoryFfi.openDatabase(
        p.absolute('assets/db/bible.db'),
        options: OpenDatabaseOptions(readOnly: true),
      );
      addTearDown(db.close);
      final count = await db.rawQuery(
        "SELECT COUNT(*) AS n, COUNT(DISTINCT book) AS b FROM verses "
        "WHERE translation = 'WLC' AND text <> ''",
      );
      expect(count.single['n'], 23213);
      expect(count.single['b'], 39);
      final gen = await db.rawQuery(
        "SELECT text FROM verses WHERE translation = 'WLC' "
        'AND book = 1 AND chapter = 1 AND verse = 1',
      );
      expect(
        gen.single['text'],
        // Exactly as published (vowel and accent marks in OSHB's order).
        '\u05D1\u05BC\u05B0\u05E8\u05B5\u05D0\u05E9\u05C1\u05B4\u0596\u05D9\u05EA \u05D1\u05BC\u05B8\u05E8\u05B8\u05A3\u05D0 \u05D0\u05B1\u05DC\u05B9\u05D4\u05B4\u0591\u05D9\u05DD \u05D0\u05B5\u05A5\u05EA \u05D4\u05B7\u05E9\u05C1\u05BC\u05B8\u05DE\u05B7\u0596\u05D9\u05B4\u05DD \u05D5\u05B0\u05D0\u05B5\u05A5\u05EA \u05D4\u05B8\u05D0\u05B8\u05BD\u05E8\u05B6\u05E5\u05C3',
      );
      // Every chapter the Hebrew numbering has is present.
      for (var book = 1; book <= 39; book++) {
        final chapters = await db.rawQuery(
          "SELECT COUNT(DISTINCT chapter) AS n FROM verses "
          "WHERE translation = 'WLC' AND book = ?",
          [book],
        );
        expect(chapters.single['n'], chaptersIn(book, BibleLanguage.he));
      }
    });
  });

  group('Hebrew reader', () {
    testWidgets('a Hebrew verse is laid out right to left', (tester) async {
      await pumpApp(
        tester,
        location: AppRoutes.chapter(1, 1),
        prefs: {'translation': 'WLC'},
        repository: FakeBibleRepository(translationCodes: ['BSB', 'WLC']),
      );
      final text = tester.widget<Text>(
        find.byWidgetPredicate(
          (w) =>
              w is Text &&
              (w.textSpan?.toPlainText().contains('WLC Text of 1:1:1') ??
                  false),
        ),
      );
      expect(text.textDirection, TextDirection.rtl);
      expect(text.style?.fontFamily, 'NotoSerifHebrew');
    });

    testWidgets('an English verse stays left to right', (tester) async {
      await pumpApp(tester, location: AppRoutes.chapter(1, 1));
      final text = tester.widget<Text>(
        find.byWidgetPredicate(
          (w) =>
              w is Text &&
              (w.textSpan?.toPlainText().contains('BSB Text of 1:1:1') ??
                  false),
        ),
      );
      expect(text.textDirection, isNull);
      expect(text.style?.fontFamily, isNot('NotoSerifHebrew'));
    });

    testWidgets('the picker offers the Old Testament only, with Hebrew names', (
      tester,
    ) async {
      await pumpApp(
        tester,
        location: AppRoutes.chapter(1, 1),
        prefs: {'translation': 'WLC'},
        repository: FakeBibleRepository(translationCodes: ['BSB', 'WLC']),
      );
      await tester.tap(find.text('בראשית 1'));
      await tester.pumpAndSettle();
      expect(find.text('בראשית'), findsOneWidget);
      expect(find.text('New Testament'), findsNothing);
      expect(find.text('Matthew'), findsNothing);
    });
  });
}
