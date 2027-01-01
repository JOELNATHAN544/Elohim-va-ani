import 'package:elohim_vaani/core/data/bible_repository.dart';
import 'package:elohim_vaani/core/providers.dart';
import 'package:elohim_vaani/core/settings/settings.dart';
import 'package:elohim_vaani/core/theme/app_theme.dart';
import 'package:elohim_vaani/features/reader/reader_screen.dart';
import 'package:elohim_vaani/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_bible_repository.dart';

Future<Widget> host(BibleRepository repo) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return ProviderScope(
    retry: noAutomaticRetry,
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      bibleRepositoryProvider.overrideWith((ref) async => repo),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const ReaderScreen(book: 1, chapter: 1),
    ),
  );
}

void main() {
  testWidgets('a failing database shows an error with a working retry', (
    tester,
  ) async {
    final repo = FakeBibleRepository(failures: 1);
    await tester.pumpWidget(await host(repo));
    await tester.pumpAndSettle();

    expect(find.text('Could not load this chapter.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.textContaining('Text of 1:1:1'), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Could not load this chapter.'), findsNothing);
    expect(find.textContaining('Text of 1:1:1'), findsOneWidget);
  });

  testWidgets('the error message does not leak exception details', (
    tester,
  ) async {
    await tester.pumpWidget(await host(FakeBibleRepository(failures: 5)));
    await tester.pumpAndSettle();
    expect(find.textContaining('database unavailable'), findsNothing);
  });
}
