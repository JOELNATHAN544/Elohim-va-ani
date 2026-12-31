import 'package:elohim_vaani/app/app.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:elohim_vaani/app/router.dart';
import 'package:elohim_vaani/core/data/bible_repository.dart';
import 'package:elohim_vaani/core/providers.dart';
import 'package:elohim_vaani/core/settings/reading_position.dart';
import 'package:elohim_vaani/core/settings/settings.dart';
import 'package:elohim_vaani/core/user_data/providers.dart';
import 'package:elohim_vaani/core/user_data/user_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' show UniqueKey;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:elohim_vaani/features/reminders/notification_service.dart';

import 'fake_bible_repository.dart';
import 'fake_notification_service.dart';
import 'fake_user_data_repository.dart';

/// Pumps the whole app with a fake repository and in-memory preferences.
/// [prefs] seeds `SharedPreferences` (for example a saved reading position).
Future<GoRouter> pumpApp(
  WidgetTester tester, {
  String location = AppRoutes.read,
  BibleRepository? repository,
  UserDataRepository? userData,
  Map<String, Object> prefs = const {},
  List<Override> overrides = const [],
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sharedPrefs = await SharedPreferences.getInstance();
  late GoRouter router;
  final defaults = <Object, Override>{
    sharedPreferencesProvider: sharedPreferencesProvider.overrideWithValue(
      sharedPrefs,
    ),
    notificationServiceProvider: notificationServiceProvider.overrideWithValue(
      FakeNotificationService(),
    ),
    userDataRepositoryProvider: userDataRepositoryProvider.overrideWith(
      (ref) async => userData ?? FakeUserDataRepository(),
    ),
    bibleRepositoryProvider: bibleRepositoryProvider.overrideWith(
      (ref) async => repository ?? FakeBibleRepository(),
    ),
  };
  await tester.pumpWidget(
    ProviderScope(
      // A fresh scope each call, so a test can restart the app by pumping again.
      key: UniqueKey(),
      retry: noAutomaticRetry,
      // Riverpod 3 refuses two overrides for one provider, so a test's own
      // override replaces the default one instead of being added to it.
      overrides: [
        for (final entry in defaults.entries)
          if (!overrides.any((o) => o.origin == entry.key)) entry.value,
        ...overrides,
        routerProvider.overrideWith((ref) {
          router = createRouter(
            initialLocation: location,
            lastPosition: () => ref.read(readingPositionProvider),
          );
          return router;
        }),
      ],
      child: const ElohimVaaniApp(),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}
