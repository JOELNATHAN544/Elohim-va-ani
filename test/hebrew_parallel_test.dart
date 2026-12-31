import 'dart:io';
import 'dart:ui' show Size;

import 'package:elohim_vaani/app/router.dart';
import 'package:elohim_vaani/core/data/verse_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_bible_repository.dart';
import 'helpers/pump_app.dart';

/// The bundled map, read straight from the file so tests do not wait on the
/// asset bundle.
final _realMap = verseMapProvider.overrideWith(
  (ref) => VerseMap.parse(File('assets/data/verse_map.csv').readAsStringSync()),
);

void main() {
  group('verse map', () {
    test('a verse that is not listed has the same number in English', () {
      expect(VerseMap.identity.englishFor(1, 1, 1), [(chapter: 1, verse: 1)]);
    });

    test('a title is not paired with the verse that follows it', () {
      final map = VerseMap.parse(
        'book,hebrew_chapter,hebrew_verse,english_chapter,english_verse\n'
        '19,3,2,3,1\n19,3,3,3,2\n',
      );
      expect(map.englishFor(19, 3, 1), isEmpty);
      expect(map.englishFor(19, 3, 2), [(chapter: 3, verse: 1)]);
      // Only the claimed verse is affected.
      expect(map.englishFor(19, 4, 1), [(chapter: 4, verse: 1)]);
    });

    test('listed verses go to their English verse, in order', () {
      final map = VerseMap.parse(
        'book,hebrew_chapter,hebrew_verse,english_chapter,english_verse\n'
        '29,3,1,2,28\n29,3,2,2,29\n19,3,1,3,1\n19,3,1,3,0\n',
      );
      expect(map.englishFor(29, 3, 1), [(chapter: 2, verse: 28)]);
      expect(map.englishFor(19, 3, 1), [
        (chapter: 3, verse: 1),
        (chapter: 3, verse: 0),
      ]);
      expect(map.englishFor(29, 3, 9), [(chapter: 3, verse: 9)]);
      expect(map.englishChapters(29, 3, [1, 2, 3]), {2, 3});
    });

    test('the bundled map has the known shifts', () {
      final map = VerseMap.parse(
        File('assets/data/verse_map.csv').readAsStringSync(),
      );
      // Joel 3 in Hebrew is Joel 2:28-32; Hebrew Joel 4 is English Joel 3.
      expect(map.englishFor(29, 3, 1), [(chapter: 2, verse: 28)]);
      expect(map.englishFor(29, 4, 1), [(chapter: 3, verse: 1)]);
      // The title of Psalm 3 is Hebrew verse 1, English has it unnumbered.
      expect(map.englishFor(19, 3, 2).single, (chapter: 3, verse: 1));
      // The title of Psalm 3 is Hebrew verse 1. Hebrew verse 2 is English
      // verse 1, so the title has no English verse and must not repeat it.
      expect(map.englishFor(19, 3, 1), isEmpty);
      expect(map.englishFor(19, 51, 1), isEmpty);
      // A verse before the shift keeps its number.
      expect(map.englishFor(19, 1, 1), [(chapter: 1, verse: 1)]);
      // Genesis 1 is numbered the same in both.
      expect(map.englishFor(1, 1, 1), [(chapter: 1, verse: 1)]);
    });
  });

  group('Hebrew with a translation beside it', () {
    final repo = FakeBibleRepository(translationCodes: ['BSB', 'KJV', 'WLC']);

    testWidgets('the paired verse is shown under the Hebrew verse', (
      tester,
    ) async {
      await pumpApp(
        tester,
        location: AppRoutes.chapter(1, 1),
        prefs: {'translation': 'WLC'},
        repository: repo,
        overrides: [_realMap],
      );
      expect(find.textContaining('WLC Text of 1:1:1'), findsOneWidget);
      expect(find.text('BSB Text of 1:1:1'), findsOneWidget);
    });

    testWidgets('verses with different numbers are matched by the map', (
      tester,
    ) async {
      await pumpApp(
        tester,
        location: AppRoutes.chapter(29, 3),
        prefs: {'translation': 'WLC'},
        repository: FakeBibleRepository(
          versesPerChapter: 40,
          translationCodes: ['BSB', 'WLC'],
        ),
        overrides: [_realMap],
      );
      // Hebrew Joel 3:1 is English Joel 2:28.
      expect(find.text('BSB Text of 29:2:28'), findsOneWidget);
    });

    testWidgets('the menu can turn it off and choose another translation', (
      tester,
    ) async {
      await pumpApp(
        tester,
        location: AppRoutes.chapter(1, 1),
        prefs: {'translation': 'WLC'},
        repository: repo,
        overrides: [_realMap],
      );
      await tester.tap(find.byTooltip('Read with Hebrew'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('KJV'));
      await tester.pumpAndSettle();
      expect(find.text('KJV Text of 1:1:1'), findsOneWidget);
      expect(find.text('BSB Text of 1:1:1'), findsNothing);
      expect(
        (await SharedPreferences.getInstance()).getString('paired_translation'),
        'KJV',
      );

      await tester.tap(find.byTooltip('Read with Hebrew'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hebrew only'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Text of 1:1:1'), findsOneWidget);
      expect(find.textContaining('WLC Text of 1:1:1'), findsOneWidget);
    });

    testWidgets('other translations show no pairing menu or second text', (
      tester,
    ) async {
      await pumpApp(
        tester,
        location: AppRoutes.chapter(1, 1),
        repository: repo,
        overrides: [_realMap],
      );
      expect(find.byTooltip('Read with Hebrew'), findsNothing);
      expect(find.textContaining('Text of 1:1:1'), findsOneWidget);
    });

    testWidgets('on a wide screen the two texts sit side by side', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        location: AppRoutes.chapter(1, 1),
        prefs: {'translation': 'WLC'},
        repository: repo,
        overrides: [_realMap],
      );
      final hebrew = tester.getTopLeft(
        find.textContaining('WLC Text of 1:1:1'),
      );
      final english = tester.getTopLeft(find.text('BSB Text of 1:1:1'));
      expect(english.dy, hebrew.dy);
      expect(english.dx, lessThan(hebrew.dx));
    });
  });
}
