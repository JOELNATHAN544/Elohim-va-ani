import 'package:elohim_vaani/app/router.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_bible_repository.dart';
import 'helpers/pump_app.dart';

void main() {
  group('ChapterLocation.tryParse', () {
    test('accepts valid chapters and an optional verse', () {
      final loc = ChapterLocation.tryParse('19', '150', '3')!;
      expect((loc.book, loc.chapter, loc.verse), (19, 150, 3));
      expect(ChapterLocation.tryParse('1', '50')!.verse, isNull);
    });

    test('rejects unknown books, chapters and junk', () {
      expect(ChapterLocation.tryParse('0', '1'), isNull);
      expect(ChapterLocation.tryParse('67', '1'), isNull);
      expect(ChapterLocation.tryParse('1', '51'), isNull);
      expect(ChapterLocation.tryParse('1', '0'), isNull);
      expect(ChapterLocation.tryParse('abc', '1'), isNull);
      expect(ChapterLocation.tryParse(null, null), isNull);
    });

    test('ignores an invalid verse instead of failing', () {
      expect(ChapterLocation.tryParse('1', '1', 'x')!.verse, isNull);
      expect(ChapterLocation.tryParse('1', '1', '0')!.verse, isNull);
    });
  });

  group('routing', () {
    testWidgets('starts on Genesis 1 and shows the bottom navigation', (
      tester,
    ) async {
      final router = await pumpApp(tester);
      expect(router.state.uri.toString(), '/read/1/1');
      expect(find.textContaining('Text of 1:1:1'), findsOneWidget);
      expect(find.text('Read'), findsOneWidget);
      expect(find.text('Daily'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('opens the requested chapter', (tester) async {
      await pumpApp(tester, location: AppRoutes.chapter(19, 23));
      expect(find.textContaining('Text of 19:23:1'), findsOneWidget);
    });

    testWidgets('a verse deep link opens its chapter', (tester) async {
      final router = await pumpApp(
        tester,
        location: AppRoutes.verse(43, 3, 16),
        repository: FakeBibleRepository(versesPerChapter: 20),
      );
      expect(router.state.uri.toString(), '/read/43/3?verse=16');
      expect(find.textContaining('Text of 43:3:16'), findsOneWidget);
    });

    testWidgets(
      'a deep-linked verse far down the chapter is scrolled into view',
      (tester) async {
        await pumpApp(
          tester,
          location: AppRoutes.chapter(19, 119, verse: 150),
          repository: FakeBibleRepository(versesPerChapter: 176),
        );
        final rect = tester.getRect(find.textContaining('Text of 19:119:150'));
        final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
        expect(rect.top, greaterThanOrEqualTo(0));
        expect(rect.bottom, lessThanOrEqualTo(screen.height));
      },
    );

    testWidgets('another verse of the same chapter is scrolled into view', (
      tester,
    ) async {
      final router = await pumpApp(
        tester,
        location: AppRoutes.chapter(19, 119, verse: 5),
        repository: FakeBibleRepository(versesPerChapter: 176),
      );
      router.go(AppRoutes.chapter(19, 119, verse: 170));
      await tester.pumpAndSettle();
      final rect = tester.getRect(find.textContaining('Text of 19:119:170'));
      final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.bottom, lessThanOrEqualTo(screen.height));
    });

    testWidgets('an invalid chapter shows a not-found page', (tester) async {
      await pumpApp(tester, location: '/read/1/99');
      expect(find.text('This page does not exist.'), findsOneWidget);
      await tester.tap(find.text('Back to reading'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Text of 1:1:1'), findsOneWidget);
    });

    testWidgets('an unknown path shows a not-found page', (tester) async {
      await pumpApp(tester, location: '/nowhere');
      expect(find.text('This page does not exist.'), findsOneWidget);
    });

    testWidgets('tabs keep their own state', (tester) async {
      final router = await pumpApp(tester, location: AppRoutes.chapter(19, 23));
      await tester.tap(find.text('Daily'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/daily');
      expect(find.text('Verse of the day'), findsOneWidget);

      await tester.tap(find.text('Read'));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), '/read/19/23');
      expect(find.textContaining('Text of 19:23:1'), findsOneWidget);
    });

    testWidgets('daily verse opens in context', (tester) async {
      final router = await pumpApp(
        tester,
        location: AppRoutes.daily,
        repository: FakeBibleRepository(versesPerChapter: 200),
      );
      await tester.tap(find.text('Read in context'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, startsWith('/read/'));
      expect(router.state.uri.queryParameters, contains('verse'));
    });

    testWidgets('daily screen offers to continue reading', (tester) async {
      final router = await pumpApp(
        tester,
        location: AppRoutes.daily,
        repository: FakeBibleRepository(versesPerChapter: 200),
        prefs: {'last_book': 19, 'last_chapter': 23},
      );
      expect(find.text('Continue reading Psalms 23'), findsOneWidget);
      await tester.tap(find.text('Continue reading Psalms 23'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/read/19/23');
    });

    testWidgets('daily screen has no continue button on first launch', (
      tester,
    ) async {
      await pumpApp(tester, location: AppRoutes.daily);
      expect(find.textContaining('Continue reading'), findsNothing);
    });

    testWidgets('settings tab opens', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Translation'), findsOneWidget);
    });
  });
}
