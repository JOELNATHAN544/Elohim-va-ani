import 'package:elohim_vaani/app/router.dart';
import 'package:elohim_vaani/core/data/hebrew_repository.dart';
import 'package:elohim_vaani/core/data/hebrew_text.dart';
import 'package:elohim_vaani/core/models/hebrew_word.dart';
import 'package:elohim_vaani/core/providers.dart';
import 'package:flutter/widgets.dart' show EditableText, ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/fake_bible_repository.dart';
import 'helpers/pump_app.dart';

void main() {
  group('typed Hebrew and Strong\'s numbers', () {
    test('plain Hebrew drops points, accents and final forms', () {
      // The same cases as tools/tests/test_build_hebrew_db.py.
      expect(plainHebrew('בְּרֵאשִׁ֖ית'), 'בראשית');
      expect(plainHebrew('בְּ/רֵאשִׁ֖ית'), 'בראשית');
      expect(plainHebrew('אֱלֹהִ֑ים'), 'אלהימ');
      expect(plainHebrew('הָאָֽרֶץ'), 'הארצ');
      expect(plainHebrew('אלהים'), plainHebrew('אֱלֹהִ֑ים'));
      expect(plainHebrew('God'), 'God');
      expect(plainHebrew(''), '');
    });

    test('Strong\'s numbers need the H', () {
      expect(strongsNumberIn('H430'), 'H430');
      expect(strongsNumberIn(' h 430 '), 'H430');
      expect(strongsNumberIn('H0430'), 'H430');
      expect(strongsNumberIn('430'), isNull);
      expect(strongsNumberIn('H'), isNull);
      expect(strongsNumberIn('Hello'), isNull);
      expect(strongsNumberIn('H12345'), isNull);
    });

    test('Hebrew letters are told from other text', () {
      expect(hasHebrewLetter('שלום'), isTrue);
      expect(hasHebrewLetter('peace'), isFalse);
    });
  });

  group('lookups in the bundled hebrew.db', () {
    late SqliteHebrewRepository repo;

    setUpAll(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      repo = await SqliteHebrewRepository.openAt(
        p.absolute('assets/db/hebrew.db'),
      );
    });

    test('a word without points finds its entry', () async {
      final found = await repo.findWord('אלהים');
      expect(found.first.strongs, 'H430');
    });

    test('a pointed word with a prefix finds the root', () async {
      // "the earth", as written in Genesis 1:1.
      final found = await repo.findWord('הָאָֽרֶץ');
      expect(found.map((e) => e.strongs), contains('H776'));
    });

    test('nonsense finds nothing', () async {
      expect(await repo.findWord('זזזזזזזז'), isEmpty);
      expect(await repo.findWord(''), isEmpty);
    });

    test('H430 lists its verses, in Bible order, each once', () async {
      final watch = Stopwatch()..start();
      final verses = await repo.occurrences('H430', limit: 5000);
      watch.stop();
      expect(verses.first, (book: 1, chapter: 1, verse: 1));
      expect(verses.toSet(), hasLength(verses.length));
      expect(verses.length, greaterThan(2000));
      int key(HebrewOccurrence o) =>
          o.book * 1000000 + o.chapter * 1000 + o.verse;
      final sorted = [...verses]..sort((a, b) => key(a).compareTo(key(b)));
      expect(verses, sorted);
      // The words_strongs index keeps this fast.
      expect(watch.elapsedMilliseconds, lessThan(2000));
    });
  });

  group('screens', () {
    final overrides = [
      hebrewRepositoryProvider.overrideWith((ref) async => _Dictionary()),
    ];
    final bible = FakeBibleRepository(translationCodes: ['BSB', 'WLC']);

    testWidgets('searching H430 shows its entry, which opens the lexicon', (
      tester,
    ) async {
      final router = await pumpApp(
        tester,
        location: AppRoutes.search,
        repository: bible,
        overrides: overrides,
      );
      await tester.enterText(find.byType(EditableText), 'H430');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('Hebrew dictionary entries'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('entry-H430')));
      await tester.pumpAndSettle();

      expect(router.state.uri.path, '/strongs/H430');
      expect(find.text('Strong\'s H430'), findsOneWidget);
      expect(find.text('Occurs 2 times'), findsOneWidget);
      expect(find.text('Genesis 1:1'), findsNothing); // Hebrew name shown
      expect(find.text('בראשית 1:1'), findsOneWidget);
      expect(find.text('mighty ones'), findsOneWidget);
    });

    testWidgets('searching in Hebrew letters finds entries', (tester) async {
      await pumpApp(
        tester,
        location: AppRoutes.search,
        repository: bible,
        overrides: overrides,
      );
      await tester.enterText(find.byType(EditableText), 'אלהים');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('entry-H430')), findsOneWidget);
    });

    testWidgets('an unknown number says so', (tester) async {
      await pumpApp(
        tester,
        location: '/strongs/H9999',
        repository: bible,
        overrides: overrides,
      );
      expect(find.text('There is no entry for H9999.'), findsOneWidget);
    });
  });
}

class _Dictionary implements HebrewRepository {
  static const _elohim = LexiconEntry(
    strongs: 'H430',
    lemma: 'אֱלֹהִים',
    transliteration: 'ʼĕlôhîym',
    pronunciation: 'el-o-heem\'',
    language: 'heb',
    derivation: '',
    definition: 'mighty ones',
    kjv: 'God',
  );

  @override
  Future<LexiconEntry?> lexicon(String strongs) async =>
      strongs == 'H430' ? _elohim : null;

  @override
  Future<List<LexiconEntry>> findWord(String text, {int limit = 8}) async =>
      plainHebrew(text) == 'אלהימ' ? [_elohim] : [];

  @override
  Future<int> countOccurrences(String strongs) async => 2;

  @override
  Future<List<HebrewOccurrence>> occurrences(
    String strongs, {
    int limit = 30,
  }) async => [
    (book: 1, chapter: 1, verse: 1),
    (book: 1, chapter: 1, verse: 2),
  ];

  @override
  Future<List<HebrewWord>> words({
    required int book,
    required int chapter,
    required int verse,
  }) async => const [];
}
