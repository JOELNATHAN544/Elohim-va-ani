import 'package:elohim_vaani/app/router.dart';
import 'package:elohim_vaani/core/data/search.dart';
import 'package:flutter/widgets.dart'
    show EditableText, InlineSpan, RichText, Scrollable, TextSpan;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show FontWeight, Icons;

import 'helpers/fake_bible_repository.dart';
import 'helpers/pump_app.dart';

SearchHit hit(
  int book,
  int chapter,
  int verse,
  String text, [
  String tr = 'BSB',
]) => SearchHit(
  translation: tr,
  book: book,
  chapter: chapter,
  verse: verse,
  text: text,
);

void main() {
  final shepherd = hit(19, 23, 1, 'The Lord is my shepherd; I shall not want.');
  final other = hit(
    43,
    10,
    11,
    'I am the good shepherd. The good shepherd lays down his life.',
  );

  Future<void> openSearch(WidgetTester tester, FakeBibleRepository repo) async {
    await pumpApp(tester, location: AppRoutes.chapter(1, 1), repository: repo);
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(EditableText), text);
    await tester.pump(const Duration(milliseconds: 300)); // debounce
    await tester.pumpAndSettle();
  }

  testWidgets('the magnifier in the reader opens search with a start message', (
    tester,
  ) async {
    final repo = FakeBibleRepository();
    await openSearch(tester, repo);
    expect(find.text('Search for a word or phrase'), findsOneWidget);
    expect(find.text('Whole Bible'), findsOneWidget);
    expect(repo.searches, isEmpty);
  });

  testWidgets(
    'typing shows results with the reference and the matched word in bold',
    (tester) async {
      final repo = FakeBibleRepository(hits: [shepherd, other]);
      await openSearch(tester, repo);
      await type(tester, 'shepherd');

      expect(repo.searches.single.query, 'shepherd');
      expect(find.text('Psalms 23:1'), findsOneWidget);
      expect(find.text('John 10:11'), findsOneWidget);
      expect(find.text('2 verses'), findsOneWidget);

      final boldWords = <String>[];
      for (final rt in tester.widgetList<RichText>(find.byType(RichText))) {
        rt.text.visitChildren((InlineSpan s) {
          if (s is TextSpan &&
              s.style?.fontWeight == FontWeight.w800 &&
              s.text != null) {
            boldWords.add(s.text!);
          }
          return true;
        });
      }
      expect(boldWords, ['shepherd', 'shepherd', 'shepherd']);
    },
  );

  testWidgets('waits until typing pauses before searching', (tester) async {
    final repo = FakeBibleRepository(hits: [shepherd]);
    await openSearch(tester, repo);
    await tester.enterText(find.byType(EditableText), 's');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(EditableText), 'sh');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(EditableText), 'she');
    expect(repo.searches, isEmpty);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect([for (final s in repo.searches) s.query], ['she']);
  });

  testWidgets('tapping a result opens the verse in the reader', (tester) async {
    final repo = FakeBibleRepository(hits: [shepherd]);
    await openSearch(tester, repo);
    await type(tester, 'shepherd');
    await tester.tap(find.text('Psalms 23:1'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Psalms 23'), findsWidgets);
    expect(find.byType(EditableText), findsNothing);
  });

  testWidgets('shows a no-results message', (tester) async {
    await openSearch(tester, FakeBibleRepository());
    await type(tester, 'zzz');
    expect(find.text('No verses found for "zzz"'), findsOneWidget);
  });

  testWidgets('shows an error and Try again recovers', (tester) async {
    final repo = FakeBibleRepository(hits: [shepherd])..failSearch = true;
    await openSearch(tester, repo);
    await type(tester, 'shepherd');
    expect(find.text('Could not search.'), findsOneWidget);
    repo.failSearch = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Psalms 23:1'), findsOneWidget);
  });

  testWidgets('the testament filters narrow the search', (tester) async {
    final repo = FakeBibleRepository(hits: [shepherd, other]);
    await openSearch(tester, repo);
    await type(tester, 'shepherd');
    expect(find.text('Psalms 23:1'), findsOneWidget);

    await tester.tap(find.text('New Testament'));
    await tester.pumpAndSettle();
    expect(repo.searches.last.scope, SearchScope.newTestament);
    expect(find.text('Psalms 23:1'), findsNothing);
    expect(find.text('John 10:11'), findsOneWidget);

    await tester.tap(find.text('Old Testament'));
    await tester.pumpAndSettle();
    expect(find.text('Psalms 23:1'), findsOneWidget);
    expect(find.text('John 10:11'), findsNothing);
  });

  testWidgets('a single book can be chosen', (tester) async {
    final repo = FakeBibleRepository(hits: [shepherd, other]);
    await openSearch(tester, repo);
    await type(tester, 'shepherd');
    await tester.ensureVisible(find.text('Choose a book'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose a book'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Psalms'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Psalms'));
    await tester.pumpAndSettle();
    expect(repo.searches.last.scope, const SearchScope.book(19));
    expect(find.text('Psalms'), findsOneWidget, reason: 'now the chip label');
    expect(find.text('Psalms 23:1'), findsOneWidget);
    expect(find.text('John 10:11'), findsNothing);
  });

  testWidgets('searches in the chosen translation', (tester) async {
    final repo = FakeBibleRepository(
      hits: [shepherd, hit(19, 23, 1, 'KJV: The LORD is my shepherd', 'KJV')],
    );
    await openSearch(tester, repo);
    await type(tester, 'shepherd');
    expect(repo.searches.last.translation, 'BSB');
    await tester.tap(find.byTooltip('Translation'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('KJV'));
    await tester.pumpAndSettle();
    expect(repo.searches.last.translation, 'KJV');
    expect(find.textContaining('KJV: The LORD'), findsOneWidget);
  });

  testWidgets('a typed reference offers to go straight there', (tester) async {
    final repo = FakeBibleRepository();
    final router = await pumpApp(
      tester,
      location: AppRoutes.chapter(1, 1),
      repository: repo,
    );
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await type(tester, 'john 3:16');
    expect(find.text('Go to John 3:16'), findsOneWidget);
    expect(
      repo.searches,
      isEmpty,
      reason: 'a reference is not searched as text',
    );
    await tester.tap(find.text('Go to John 3:16'));
    await tester.pumpAndSettle();
    expect(router.state.uri.toString(), '/read/43/3?verse=16');
  });

  testWidgets('a chapter reference without a verse opens the chapter', (
    tester,
  ) async {
    final router = await pumpApp(tester, location: AppRoutes.chapter(1, 1));
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await type(tester, 'ps 23');
    await tester.tap(find.text('Go to Psalms 23'));
    await tester.pumpAndSettle();
    expect(router.state.uri.toString(), '/read/19/23');
  });

  testWidgets('the clear button empties the search', (tester) async {
    final repo = FakeBibleRepository(hits: [shepherd]);
    await openSearch(tester, repo);
    await type(tester, 'shepherd');
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Search for a word or phrase'), findsOneWidget);
    expect(find.text('Psalms 23:1'), findsNothing);
  });

  testWidgets('the back button returns to the reader', (tester) async {
    final router = await pumpApp(tester, location: AppRoutes.chapter(1, 1));
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.search);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/read/1/1');
  });
}
