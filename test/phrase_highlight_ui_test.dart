import 'package:elohim_vaani/app/router.dart';
import 'package:elohim_vaani/core/user_data/user_data.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_user_data_repository.dart';
import 'helpers/pump_app.dart';

Future<void> _select(WidgetTester tester, int verse) async {
  await tester.tap(find.textContaining('Text of 43:3:$verse'));
  await tester.pumpAndSettle();
}

/// Selects a word by double tapping the start of the verse text in the sheet.
Future<void> _chooseFirstWord(WidgetTester tester) async {
  final at =
      tester.getTopLeft(find.byKey(const Key('phrase-text'))) +
      const Offset(6, 8);
  await tester.tapAt(at);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tapAt(at);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('highlight words in a verse and see them in the reader', (
    tester,
  ) async {
    final data = FakeUserDataRepository();
    await pumpApp(tester, location: AppRoutes.chapter(43, 3), userData: data);
    await _select(tester, 2);
    await tester.tap(find.text('Highlight words'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Touch and hold a word'), findsOneWidget);

    // Nothing chosen yet: a color does nothing.
    await tester.tap(find.byKey(const Key('phrase-color-green')));
    await tester.pumpAndSettle();
    expect(await data.phraseHighlights(), isEmpty);

    await _chooseFirstWord(tester);
    await tester.tap(find.byKey(const Key('phrase-color-green')));
    await tester.pumpAndSettle();
    final saved = (await data.phraseHighlights()).single;
    expect(saved.translation, 'BSB');
    expect(saved.quote, 'BSB');
    expect(saved.start, 0);
    expect(saved.end, 3);
    expect(saved.color, HighlightColor.green);
    expect(saved.ref, (book: 43, chapter: 3, verse: 2));

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    // The reader draws that part with a background and the rest without.
    final spans = <TextSpan>[];
    for (final w in tester.widgetList<RichText>(find.byType(RichText))) {
      w.text.visitChildren((s) {
        if (s is TextSpan && s.text == 'BSB') spans.add(s);
        return true;
      });
    }
    expect(spans, isNotEmpty);
    expect(spans.first.style?.backgroundColor, isNotNull);
  });

  testWidgets('word highlights can be removed from a verse', (tester) async {
    final data = FakeUserDataRepository();
    await data.addPhraseHighlight(
      (book: 43, chapter: 3, verse: 2),
      translation: 'BSB',
      start: 0,
      end: 3,
      quote: 'BSB',
      color: HighlightColor.pink,
    );
    await pumpApp(tester, location: AppRoutes.chapter(43, 3), userData: data);
    await _select(tester, 2);
    await tester.tap(find.text('Highlight words'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('phrase-clear')));
    await tester.pumpAndSettle();
    expect(await data.phraseHighlights(), isEmpty);
  });

  testWidgets('a highlight from another translation is not shown', (
    tester,
  ) async {
    final data = FakeUserDataRepository();
    await data.addPhraseHighlight(
      (book: 43, chapter: 3, verse: 2),
      translation: 'KJV',
      start: 0,
      end: 3,
      quote: 'BSB',
      color: HighlightColor.pink,
    );
    await pumpApp(tester, location: AppRoutes.chapter(43, 3), userData: data);
    for (final w in tester.widgetList<RichText>(find.byType(RichText))) {
      w.text.visitChildren((s) {
        if (s is TextSpan) {
          expect(s.style?.backgroundColor, isNull);
        }
        return true;
      });
    }
  });

  testWidgets('saved words are listed with their words and can be removed', (
    tester,
  ) async {
    final data = FakeUserDataRepository();
    await data.addPhraseHighlight(
      (book: 43, chapter: 3, verse: 16),
      translation: 'BSB',
      start: 0,
      end: 3,
      quote: 'BSB',
      color: HighlightColor.blue,
    );
    await pumpApp(tester, location: AppRoutes.saved, userData: data);
    await tester.tap(find.text('Highlights'));
    await tester.pumpAndSettle();
    expect(find.text('John 3:16'), findsOneWidget);
    expect(find.text('“BSB”'), findsOneWidget);
    await tester.drag(find.text('“BSB”'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(await data.phraseHighlights(), isEmpty);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await data.phraseHighlights(), hasLength(1));
  });
}
