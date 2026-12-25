import 'dart:ui' show Size;

import 'package:elohim_vaani/app/router.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_bible_repository.dart';
import 'helpers/pump_app.dart';

/// Checks for issue #26: large text, touch targets and screen reader labels.
void main() {
  /// A small phone at 200% text scale, the harshest common setting.
  void bigText(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 640) * 3;
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
  }

  final repo = FakeBibleRepository(versesPerChapter: 40);

  group('200% text scale has no overflow', () {
    for (final entry in {
      'reader': AppRoutes.chapter(1, 1),
      'daily verse': AppRoutes.daily,
      'settings': AppRoutes.settings,
      'saved': AppRoutes.saved,
      'search': AppRoutes.search,
      'not found': '/does-not-exist',
    }.entries) {
      testWidgets(entry.key, (tester) async {
        bigText(tester);
        await pumpApp(tester, location: entry.value, repository: repo);
        // A RenderFlex overflow is reported as a test exception.
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('daily verse picture card and share sheet', (tester) async {
      bigText(tester);
      await pumpApp(
        tester,
        location: AppRoutes.daily,
        repository: FakeBibleRepository(versesPerChapter: 200),
      );
      await tester.ensureVisible(find.text('Share'));
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      expect(find.text('Share as image'), findsOneWidget);
      await tester.tap(find.text('Share as image'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('verse action bar', (tester) async {
      bigText(tester);
      await pumpApp(
        tester,
        location: AppRoutes.chapter(1, 1),
        repository: repo,
      );
      await tester.tap(find.textContaining('Text of 1:1:2').first);
      await tester.pumpAndSettle();
      expect(find.text('Bookmark'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('chapter picker', (tester) async {
      bigText(tester);
      await pumpApp(
        tester,
        location: AppRoutes.chapter(1, 1),
        repository: repo,
      );
      await tester.tap(find.textContaining('Genesis 1').first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Genesis'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('touch targets and labels', () {
    for (final entry in {
      'reader': AppRoutes.chapter(1, 1),
      'daily verse': AppRoutes.daily,
      'settings': AppRoutes.settings,
    }.entries) {
      testWidgets('${entry.key}: targets are at least 48dp', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpApp(tester, location: entry.value, repository: repo);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        handle.dispose();
      });

      testWidgets('${entry.key}: tappable things have labels', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpApp(tester, location: entry.value, repository: repo);
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      });
    }
  });

  group('screen reader', () {
    testWidgets('a verse reads as one phrase', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        location: AppRoutes.chapter(1, 1),
        repository: repo,
      );
      expect(
        find.bySemanticsLabel('Verse 3: OEB Text of 1:1:3'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('settings sections are headings', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester, location: AppRoutes.settings, repository: repo);
      final heading = tester.getSemantics(find.text('Appearance'));
      expect(heading.getSemanticsData().flagsCollection.isHeader, isTrue);
      handle.dispose();
    });

    testWidgets('chapter buttons say "Chapter N"', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        location: AppRoutes.chapter(1, 1),
        repository: repo,
      );
      await tester.tap(find.textContaining('Genesis 1').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Genesis'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Chapter 7'), findsOneWidget);
      handle.dispose();
    });
  });
}
