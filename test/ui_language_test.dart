import 'package:elohim_vaani/app/router.dart';
import 'package:elohim_vaani/core/settings/settings.dart';
import 'package:elohim_vaani/features/reminders/notification_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/pump_app.dart';

Future<void> showLanguages(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(const Key('language-fr')),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 200));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the menu language follows the phone until one is chosen', (
    tester,
  ) async {
    await pumpApp(tester, location: AppRoutes.settings);
    expect(find.text('Appearance'), findsOneWidget);
    await showLanguages(tester);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Phone language'), findsOneWidget);
  });

  testWidgets('choosing French changes the menus and is remembered', (
    tester,
  ) async {
    await pumpApp(tester, location: AppRoutes.settings);
    await showLanguages(tester);
    await tester.tap(find.byKey(const Key('language-fr')));
    await tester.pumpAndSettle();
    expect(find.text('Langue'), findsOneWidget);
    expect(find.text('Réglages'), findsWidgets);
    expect(
      (await SharedPreferences.getInstance()).getString('ui_language'),
      'fr',
    );
  });

  testWidgets('choosing the phone language again removes the choice', (
    tester,
  ) async {
    await pumpApp(
      tester,
      location: AppRoutes.settings,
      prefs: {'ui_language': 'es'},
    );
    expect(find.text('Apariencia'), findsOneWidget);
    await showLanguages(tester);
    await tester.tap(find.byKey(const Key('language-system')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).containsKey('ui_language'),
      isFalse,
    );
  });

  testWidgets('navigation and the reader are translated', (tester) async {
    await pumpApp(
      tester,
      location: AppRoutes.chapter(1, 1),
      prefs: {'ui_language': 'es'},
    );
    expect(find.text('Leer'), findsOneWidget);
    expect(find.text('Del día'), findsOneWidget);
    expect(find.text('Guardados'), findsOneWidget);
  });

  test('an unknown saved language is ignored', () async {
    SharedPreferences.setMockInitialValues({'ui_language': 'xx'});
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(
          await SharedPreferences.getInstance(),
        ),
      ],
    );
    addTearDown(container.dispose);
    expect(container.read(settingsProvider).languageCode, isNull);
    await container.read(settingsProvider.notifier).setLanguage('fr');
    expect(container.read(settingsProvider).languageCode, 'fr');
    await container.read(settingsProvider.notifier).setLanguage(null);
    expect(container.read(settingsProvider).languageCode, isNull);
  });

  test(
    'reminder texts use the chosen language, then the phone, then English',
    () {
      expect(reminderStrings('fr').verseOfTheDay, 'Verset du jour');
      expect(reminderStrings('es').verseOfTheDay, 'Versículo del día');
      expect(reminderStrings('en').verseOfTheDay, 'Verse of the day');
      expect(reminderStrings().verseOfTheDay, isNotEmpty);
    },
  );
}
