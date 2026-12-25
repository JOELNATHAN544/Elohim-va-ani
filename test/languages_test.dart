import 'package:elohim_vaani/app/router.dart';
import 'package:elohim_vaani/core/data/books.dart';
import 'package:elohim_vaani/core/data/languages.dart';
import 'package:elohim_vaani/core/data/search.dart';
import 'package:elohim_vaani/features/daily_verse/verse_list.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_bible_repository.dart';
import 'helpers/pump_app.dart';

void main() {
  group('languages', () {
    test('every translation has a language', () {
      expect(languageOf('BSB'), BibleLanguage.en);
      expect(languageOf('PGR'), BibleLanguage.fr);
      expect(languageOf('RV1909'), BibleLanguage.es);
      expect(languageOf('unknown'), BibleLanguage.en);
    });

    test('translations are grouped by language, empty languages left out', () {
      final groups = groupByLanguage(['RV1909', 'KJV', 'BSB']);
      expect(groups.map((g) => g.$1), [BibleLanguage.en, BibleLanguage.es]);
      expect(groups.first.$2, ['KJV', 'BSB']);
      expect(groupByLanguage(const []), isEmpty);
    });

    test('there is a French and a Spanish name for each of the 66 books', () {
      expect(frenchBookNames, hasLength(66));
      expect(spanishBookNames, hasLength(66));
      expect(bookName(43, BibleLanguage.fr), 'Jean');
      expect(bookName(43, BibleLanguage.es), 'Juan');
      expect(bookName(19, BibleLanguage.es), 'Salmos');
      expect(bookName(19), 'Psalms');
      // Numbered books keep the number in the same place.
      for (final b in bibleBooks) {
        final en = b.name;
        for (final n in [
          bookName(b.id, BibleLanguage.fr),
          bookName(b.id, BibleLanguage.es),
        ]) {
          expect(
            RegExp(r'^\d').hasMatch(n),
            RegExp(r'^\d').hasMatch(en),
            reason: '$en / $n',
          );
        }
      }
    });

    test(
      'a daily reference is labelled in the language of the translation',
      () {
        const r = DailyReference(43, 3, 16);
        expect(r.label, 'John 3:16');
        expect(r.labelIn(BibleLanguage.es), 'Juan 3:16');
        expect(r.labelIn(BibleLanguage.fr), 'Jean 3:16');
      },
    );

    test('references can be typed in English, French or Spanish', () {
      String? p(String s) => parseReference(s)?.label();
      expect(p('Juan 3:16'), 'John 3:16');
      expect(p('Jean 3:16'), 'John 3:16');
      expect(p('Salmos 23'), 'Psalms 23');
      expect(p('Psaumes 23'), 'Psalms 23');
      expect(p('Génesis 1'), 'Genesis 1');
      expect(p('genese 1:1'), 'Genesis 1:1');
      expect(p('1 Corintios 13'), '1 Corinthians 13');
      expect(p('Apocalipsis 22'), 'Revelation 22');
      expect(parseReference('Jud 1'), isNull, reason: 'Judges or Jude');
      expect(parseReference('Juan 3:16')!.label(BibleLanguage.es), 'Juan 3:16');
    });
  });

  group('screens', () {
    testWidgets('the translation menu is grouped by language', (tester) async {
      await pumpApp(
        tester,
        location: AppRoutes.chapter(43, 3),
        repository: FakeBibleRepository(
          translationCodes: ['BSB', 'KJV', 'PGR', 'RV1909'],
        ),
      );
      await tester.tap(find.text('BSB').last);
      await tester.pumpAndSettle();
      expect(find.text('English'), findsOneWidget);
      expect(find.text('Français'), findsOneWidget);
      expect(find.text('Español'), findsOneWidget);
      expect(find.text('RV1909 · Reina-Valera (1909)'), findsOneWidget);
    });

    testWidgets('a Spanish reader sees Spanish book names', (tester) async {
      await pumpApp(
        tester,
        location: AppRoutes.chapter(43, 3),
        prefs: {'translation': 'RV1909'},
        repository: FakeBibleRepository(translationCodes: ['BSB', 'RV1909']),
      );
      expect(find.text('Juan 3'), findsOneWidget);
      await tester.tap(find.text('Juan 3'));
      await tester.pumpAndSettle();
      expect(find.text('Génesis'), findsOneWidget);
      expect(find.text('Genesis'), findsNothing);
    });

    testWidgets('settings show a heading for each language', (tester) async {
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        repository: FakeBibleRepository(
          translationCodes: ['BSB', 'PGR', 'RV1909'],
        ),
      );
      expect(find.text('English'), findsOneWidget);
      expect(find.text('Français'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Español'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Español'), findsOneWidget);
    });
  });
}
