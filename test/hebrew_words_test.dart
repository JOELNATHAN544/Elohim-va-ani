import 'package:elohim_vaani/app/router.dart';
import 'package:elohim_vaani/core/data/hebrew_repository.dart';
import 'package:elohim_vaani/core/models/hebrew_word.dart';
import 'package:elohim_vaani/core/providers.dart';
import 'package:elohim_vaani/features/hebrew/morphology.dart';
import 'package:flutter/widgets.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/fake_bible_repository.dart';
import 'helpers/pump_app.dart';

void main() {
  group('grammar codes', () {
    test('nouns', () {
      expect(describeMorph('HNcfsa'), [
        'noun, common, feminine, singular, absolute',
      ]);
      expect(describeMorph('HNp'), ['noun, proper name']);
    });

    test('verbs: finite, participle and infinitive', () {
      expect(describeMorph('HVqp3ms'), [
        'verb, Qal, perfect, third person, masculine, singular',
      ]);
      expect(describeMorph('HVqrmsa'), [
        'verb, Qal, active participle, masculine, singular, absolute',
      ]);
      expect(describeMorph('HVhc'), ['verb, Hiphil, infinitive construct']);
    });

    test('a word with prefixes has one description for each part', () {
      expect(describeMorph('HC/Td/Ncbsa'), [
        'conjunction',
        'particle, definite article',
        'noun, common, both genders, singular, absolute',
      ]);
    });

    test('Aramaic stems and unknown codes are not hidden', () {
      expect(describeMorph('AVqp3ms').single, contains('Peal'));
      expect(describeMorph('HZ'), ['Z']);
      expect(describeMorph('H'), ['H']);
    });
  });

  group('word data (the bundled hebrew.db)', () {
    late SqliteHebrewRepository repo;

    setUpAll(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      repo = await SqliteHebrewRepository.openAt(
        p.absolute('assets/db/hebrew.db'),
      );
    });

    test('Genesis 1:1 has 7 words with the right Strong\'s numbers', () async {
      final words = await repo.words(book: 1, chapter: 1, verse: 1);
      expect(words.map((w) => w.strongs), [
        'H7225',
        'H1254',
        'H430',
        'H853',
        'H8064',
        'H853',
        'H776',
      ]);
      expect(words.first.surface, startsWith('\u05d1'));
      expect(words.last.trail, '\u05c3');
    });

    test('every word of Genesis 1:1 has a dictionary entry', () async {
      for (final w in await repo.words(book: 1, chapter: 1, verse: 1)) {
        final entry = await repo.lexicon(w.strongs!);
        expect(entry, isNotNull, reason: w.strongs);
        expect(entry!.transliteration, isNotEmpty);
        expect(entry.definition, isNotEmpty);
      }
      final elohim = await repo.lexicon('H430');
      expect(elohim!.transliteration, 'ʼĕlôhîym');
      expect(elohim.kjv, contains('God'));
    });

    test('occurrences count every word and list each verse once', () async {
      expect(await repo.countOccurrences('H430'), greaterThan(2000));
      final first = await repo.occurrences('H430', limit: 5);
      expect(first.first, (book: 1, chapter: 1, verse: 1));
      expect(first.toSet(), hasLength(5));
      expect(await repo.countOccurrences('H99999'), 0);
      expect(await repo.lexicon('H99999'), isNull);
    });
  });

  group('word sheet', () {
    final bible = FakeBibleRepository(translationCodes: ['BSB', 'WLC']);
    final overrides = [
      hebrewRepositoryProvider.overrideWith((ref) async => _FakeHebrew()),
    ];

    testWidgets('selecting a Hebrew verse offers the word study', (
      tester,
    ) async {
      await pumpApp(
        tester,
        location: AppRoutes.chapter(1, 1),
        prefs: {'translation': 'WLC'},
        repository: bible,
        overrides: overrides,
      );
      await tester.tap(find.textContaining('WLC Text of 1:1:1').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Words'));
      await tester.pumpAndSettle();

      expect(find.text('Hebrew words · בראשית 1:1'), findsOneWidget);
      // The first word is selected: its entry is shown.
      expect(find.text('Strong\'s H7225'), findsOneWidget);
      expect(find.text('beginning'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('word-1')));
      await tester.pumpAndSettle();
      expect(find.text('Strong\'s H1254'), findsOneWidget);
      expect(find.text('to create'), findsOneWidget);
      expect(
        find.text('verb, Qal, perfect, third person, masculine, singular'),
        findsOneWidget,
      );
      expect(find.text('Occurs 3 times'), findsOneWidget);
    });

    testWidgets('a word that is a bare prefix still shows its grammar', (
      tester,
    ) async {
      await pumpApp(
        tester,
        location: AppRoutes.chapter(1, 1),
        prefs: {'translation': 'WLC'},
        repository: bible,
        overrides: overrides,
      );
      await tester.tap(find.textContaining('WLC Text of 1:1:1').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Words'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('word-2')));
      await tester.pumpAndSettle();
      expect(find.text('preposition'), findsOneWidget);
      expect(find.textContaining('Occurs'), findsNothing);
    });

    testWidgets('other translations have no word study', (tester) async {
      await pumpApp(
        tester,
        location: AppRoutes.chapter(1, 1),
        repository: bible,
      );
      await tester.tap(find.textContaining('BSB Text of 1:1:1').first);
      await tester.pumpAndSettle();
      expect(find.text('Words'), findsNothing);
    });
  });
}

class _FakeHebrew implements HebrewRepository {
  static const _words = [
    HebrewWord(
      position: 1,
      surface: 'בְּרֵאשִׁית',
      trail: '',
      lemma: 'b/7225',
      strongs: 'H7225',
      morph: 'HR/Ncfsa',
    ),
    HebrewWord(
      position: 2,
      surface: 'בָּרָא',
      trail: '',
      lemma: '1254 a',
      strongs: 'H1254',
      morph: 'HVqp3ms',
    ),
    HebrewWord(
      position: 3,
      surface: 'לְ',
      trail: '',
      lemma: 'l',
      strongs: null,
      morph: 'HR',
    ),
  ];

  @override
  Future<List<HebrewWord>> words({
    required int book,
    required int chapter,
    required int verse,
  }) async => _words;

  @override
  Future<LexiconEntry?> lexicon(String strongs) async => LexiconEntry(
    strongs: strongs,
    lemma: 'lemma-$strongs',
    transliteration: 'xlit-$strongs',
    pronunciation: '',
    language: 'heb',
    derivation: '',
    definition: strongs == 'H7225' ? 'beginning' : 'to create',
    kjv: '',
  );

  @override
  Future<List<LexiconEntry>> findWord(String text, {int limit = 8}) async => [];

  @override
  Future<int> countOccurrences(String strongs) async => 3;

  @override
  Future<List<HebrewOccurrence>> occurrences(
    String strongs, {
    int limit = 30,
  }) async => [(book: 1, chapter: 1, verse: 1)];
}
