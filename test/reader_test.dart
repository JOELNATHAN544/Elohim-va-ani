import 'package:elohim_vaani/app/router.dart';
import 'package:elohim_vaani/core/settings/reading_position.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:elohim_vaani/features/reader/chapter_picker.dart';

import 'helpers/fake_bible_repository.dart';
import 'helpers/pump_app.dart';

/// The picker sheet's own scrollable (the page behind it also scrolls).
Finder get sheetScroll => find
    .descendant(
      of: find.byType(ChapterPickerSheet),
      matching: find.byType(Scrollable),
    )
    .first;

void main() {
  group('chapter picker', () {
    testWidgets('pick Psalms then chapter 150 opens that chapter', (
      tester,
    ) async {
      final router = await pumpApp(tester);

      await tester.tap(find.text('Genesis 1'));
      await tester.pumpAndSettle();
      expect(find.text('Old Testament'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Psalms'),
        300,
        scrollable: sheetScroll,
      );
      await tester.tap(find.text('Psalms'));
      await tester.pumpAndSettle();
      expect(find.text('150 chapters'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('150'),
        300,
        scrollable: sheetScroll,
      );
      await tester.tap(find.text('150'));
      await tester.pumpAndSettle();

      expect(router.state.uri.path, '/read/19/150');
      expect(find.text('Psalms 150'), findsOneWidget);
      expect(find.textContaining('Text of 19:150:1'), findsOneWidget);
    });

    testWidgets('lists both testaments and all 66 books are reachable', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.text('Genesis 1'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('New Testament'),
        400,
        scrollable: sheetScroll,
      );
      await tester.scrollUntilVisible(
        find.text('Revelation'),
        400,
        scrollable: sheetScroll,
      );
      expect(find.text('22'), findsOneWidget); // its chapter count
    });

    testWidgets('the back arrow returns to the book list', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('Genesis 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Genesis').first);
      await tester.pumpAndSettle();
      expect(find.text('50 chapters'), findsOneWidget);
      await tester.tap(find.byTooltip('All books'));
      await tester.pumpAndSettle();
      expect(find.text('Old Testament'), findsOneWidget);
    });
  });

  group('previous and next chapter', () {
    Future<void> swipeLeft(WidgetTester tester) async {
      await tester.fling(
        find.byType(SingleChildScrollView),
        const Offset(-300, 0),
        1500,
      );
      await tester.pumpAndSettle();
    }

    Future<void> swipeRight(WidgetTester tester) async {
      await tester.fling(
        find.byType(SingleChildScrollView),
        const Offset(300, 0),
        1500,
      );
      await tester.pumpAndSettle();
    }

    testWidgets('there are no previous and next buttons', (tester) async {
      await pumpApp(tester, location: AppRoutes.chapter(19, 23));
      expect(find.text('Previous'), findsNothing);
      expect(find.text('Next'), findsNothing);
      expect(find.text('Previous chapter'), findsNothing);
    });

    testWidgets(
      'swiping left goes to the next chapter, right to the previous',
      (tester) async {
        final router = await pumpApp(
          tester,
          location: AppRoutes.chapter(19, 23),
        );
        await swipeLeft(tester);
        expect(router.state.uri.path, '/read/19/24');
        await swipeRight(tester);
        expect(router.state.uri.path, '/read/19/23');
      },
    );

    testWidgets('swiping crosses book boundaries', (tester) async {
      final router = await pumpApp(tester, location: AppRoutes.chapter(1, 50));
      await swipeLeft(tester);
      expect(router.state.uri.path, '/read/2/1');
      await swipeRight(tester);
      expect(router.state.uri.path, '/read/1/50');
    });

    testWidgets(
      'swiping does nothing before Genesis 1 or after Revelation 22',
      (tester) async {
        final router = await pumpApp(tester, location: AppRoutes.chapter(1, 1));
        await swipeRight(tester);
        expect(router.state.uri.path, '/read/1/1');
        await pumpApp(tester, location: AppRoutes.chapter(66, 22));
        await swipeLeft(tester);
        expect(find.textContaining('Revelation 22'), findsWidgets);
      },
    );

    testWidgets('screen readers get previous and next chapter actions', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final router = await pumpApp(tester, location: AppRoutes.chapter(19, 23));
      final actions = tester
          .widgetList<Semantics>(find.byType(Semantics))
          .expand(
            (s) =>
                s.properties.customSemanticsActions?.keys ??
                <CustomSemanticsAction>[],
          )
          .map((a) => a.label)
          .toSet();
      expect(actions, containsAll(['Previous chapter', 'Next chapter']));
      expect(router.state.uri.path, '/read/19/23');
      handle.dispose();
    });
  });

  group('verse selection', () {
    testWidgets(
      'tapping a verse shows actions and Copy puts it on the clipboard',
      (tester) async {
        String? copied;
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'Clipboard.setData') {
              copied = (call.arguments as Map)['text'] as String;
            }
            return null;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          ),
        );
        await pumpApp(tester, location: AppRoutes.chapter(43, 3));

        expect(find.text('Copy'), findsNothing);
        await tester.tap(find.textContaining('Text of 43:3:2'));
        await tester.pumpAndSettle();
        expect(find.text('Copy'), findsOneWidget);

        await tester.tap(find.text('Copy'));
        await tester.pumpAndSettle();
        expect(copied, 'BSB Text of 43:3:2\n— John 3:2 (BSB)');
        expect(find.text('Copied'), findsOneWidget);
        expect(find.text('Copy'), findsNothing);
      },
    );

    testWidgets('the close button clears the selection', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.textContaining('Text of 1:1:1'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Clear selection'));
      await tester.pumpAndSettle();
      expect(find.text('Copy'), findsNothing);
    });
  });

  group('translations', () {
    testWidgets('switching translation keeps the same chapter', (tester) async {
      final router = await pumpApp(tester, location: AppRoutes.chapter(19, 23));
      expect(find.textContaining('BSB Text of 19:23:1'), findsOneWidget);

      await tester.tap(find.byTooltip('Translation'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('KJV · King James Version'));
      await tester.pumpAndSettle();

      expect(router.state.uri.path, '/read/19/23');
      expect(find.textContaining('KJV Text of 19:23:1'), findsOneWidget);
      expect(find.textContaining('BSB Text of'), findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('translation'), 'KJV');
    });

    testWidgets('a verse missing from a translation shows a placeholder', (
      tester,
    ) async {
      await pumpApp(
        tester,
        repository: FakeBibleRepository(
          versesPerChapter: 5,
          missingVerses: {3},
        ),
      );
      expect(
        find.textContaining('3  (not in this translation)'),
        findsOneWidget,
      );
      expect(find.textContaining('Text of 1:1:4'), findsOneWidget);
    });

    testWidgets('an empty chapter shows a message instead of crashing', (
      tester,
    ) async {
      await pumpApp(
        tester,
        repository: FakeBibleRepository(versesPerChapter: 0),
      );
      expect(
        find.textContaining('No text found for this chapter'),
        findsOneWidget,
      );
    });
  });

  group('remembering the reading position', () {
    testWidgets('opening a chapter saves it', (tester) async {
      await pumpApp(tester, location: AppRoutes.chapter(43, 3));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('last_book'), 43);
      expect(prefs.getInt('last_chapter'), 3);
    });

    testWidgets('the Read tab reopens the saved chapter', (tester) async {
      final router = await pumpApp(
        tester,
        prefs: {'last_book': 19, 'last_chapter': 23},
      );
      expect(router.state.uri.path, '/read/19/23');
      expect(find.text('Psalms 23'), findsOneWidget);
    });

    testWidgets('an invalid saved position falls back to Genesis 1', (
      tester,
    ) async {
      final router = await pumpApp(
        tester,
        prefs: {'last_book': 99, 'last_chapter': 1},
      );
      expect(router.state.uri.path, '/read/1/1');
    });

    testWidgets('scroll position is saved after scrolling and restored', (
      tester,
    ) async {
      final repo = FakeBibleRepository(versesPerChapter: 120);
      await pumpApp(
        tester,
        location: AppRoutes.chapter(19, 119),
        repository: repo,
      );

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -2500),
      );
      await tester.pumpAndSettle(const Duration(seconds: 1));

      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getDouble('last_scroll')!;
      expect(saved, greaterThan(0.1));
      expect(saved, lessThanOrEqualTo(1.0));

      // "Restart": open the Read tab again with the saved preferences.
      await pumpApp(
        tester,
        repository: repo,
        prefs: {'last_book': 19, 'last_chapter': 119, 'last_scroll': saved},
      );
      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      final restored =
          scrollable.position.pixels / scrollable.position.maxScrollExtent;
      expect(restored, closeTo(saved, 0.02));
    });

    test('ReadingPosition.validated rejects out-of-range values', () {
      expect(ReadingPosition.validated(1, 50, 0), isNotNull);
      expect(ReadingPosition.validated(1, 51, 0), isNull);
    });
  });
}
