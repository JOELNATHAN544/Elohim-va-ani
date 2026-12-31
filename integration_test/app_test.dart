import 'package:elohim_vaani/main.dart' as app;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart';

/// End to end check on a real device or emulator, with the real bundled
/// Bible database: open the app, pick a chapter, read it, open the daily verse.
///
/// Run with: `flutter test integration_test -d <device id>`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('pick a chapter, read it, open the daily verse', (tester) async {
    app.main();
    // The first launch installs the 8 MB database, so allow some time.
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await _settle(tester, find.textContaining('Genesis 1'));

    // Open the picker and choose John 3.
    await tester.tap(find.textContaining('Genesis 1').first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('John'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('John'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3').first);
    await tester.pumpAndSettle();

    // Its verses are on screen.
    expect(find.textContaining('John 3'), findsWidgets);
    expect(find.textContaining('Nicodemus'), findsWidgets);

    // The daily verse tab shows a verse and its reference.
    await tester.tap(find.text('Daily'));
    await _settle(tester, find.text('Verse of the day'));
    expect(find.text('Read in context'), findsOneWidget);
  });

  // Evidence for issue #31: the phone's own SQLite must support the FTS4
  // module and tokenizer that the bundled search index uses.
  testWidgets('this device supports the FTS4 search index', (tester) async {
    final db = await openDatabase(inMemoryDatabasePath);
    await db.execute(
      'CREATE VIRTUAL TABLE t USING fts4(text, '
      'tokenize=unicode61 "remove_diacritics=1")',
    );
    await db.insert('t', {'text': 'Jésus pleura'});
    final rows = await db.rawQuery("SELECT * FROM t WHERE t MATCH 'jesus'");
    expect(rows, hasLength(1), reason: 'accent-insensitive match');
    final version = await db.rawQuery('SELECT sqlite_version() AS v');
    // ignore: avoid_print
    print('SQLite on this device: ${version.single['v']}');
    await db.close();
  });

  testWidgets(
    'search finds Psalm 23 in the real database',
    timeout: const Timeout(Duration(minutes: 4)),
    (tester) async {
      // A specific phrase, because the results list builds only the rows on
      // screen and a broad word would put Psalm 23 far below them.
      // A focused text field blinks its cursor forever, so pumpAndSettle would
      // never finish on the search screen: pump for a set time instead.
      app.main();
      await _pumpFor(tester, const Duration(seconds: 2));
      await _settle(tester, find.byTooltip('Search'));
      _log('app is up');
      await tester.tap(find.byTooltip('Search'));
      await _pumpFor(tester, const Duration(seconds: 1));
      await _settle(tester, find.byType(EditableText));
      _log('search screen is open');
      await tester.enterText(find.byType(EditableText), '"is my shepherd"');
      await _settle(tester, find.text('Psalms 23:1'));
      _log('results are showing');
      expect(find.text('Psalms 23:1'), findsOneWidget);
    },
  );
}

void _log(String message) {
  // ignore: avoid_print
  print('[integration] ${DateTime.now().toIso8601String()} $message');
}

/// Pumps frames for [duration] without waiting for the screen to go idle.
Future<void> _pumpFor(WidgetTester tester, Duration duration) async {
  final end = DateTime.now().add(duration);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Pumps until [finder] matches, or fails after about a minute.
Future<void> _settle(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 120; i++) {
    await tester.pump(const Duration(milliseconds: 500));
    if (finder.evaluate().isNotEmpty) return;
  }
  _log('timed out waiting for $finder');
  fail('Timed out waiting for $finder');
}
