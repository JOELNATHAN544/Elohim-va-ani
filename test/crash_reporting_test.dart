import 'package:elohim_vaani/app/router.dart';
import 'package:elohim_vaani/core/errors/crash_reporting.dart';
import 'package:elohim_vaani/core/settings/settings.dart';
import 'package:flutter/foundation.dart' show Key;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Scrollable, Switch;
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_crash_backend.dart';
import 'helpers/pump_app.dart';

void main() {
  group('CrashReportingErrorReporter', () {
    test('forwards errors while collection is on', () {
      final backend = FakeCrashBackend()..enabled = true;
      CrashReportingErrorReporter(backend)
          .report(StateError('boom'), StackTrace.current, fatal: true);
      expect(backend.recorded.single.$1, isA<StateError>());
      expect(backend.recorded.single.$2, isTrue);
    });

    test('sends nothing while collection is off', () {
      final backend = FakeCrashBackend();
      CrashReportingErrorReporter(backend)
          .report(StateError('boom'), StackTrace.current);
      expect(backend.recorded, isEmpty);
    });
  });

  test('crash reporting is off by default', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    expect(container.read(settingsProvider).crashReportingOptIn, isFalse);
  });

  group('startup', () {
    testWidgets('nothing is enabled before the user opts in', (tester) async {
      final backend = FakeCrashBackend();
      await pumpApp(
        tester,
        overrides: [crashBackendProvider.overrideWithValue(backend)],
      );
      expect(backend.enableCalls, everyElement(isFalse));
      expect(backend.enabled, isFalse);
    });

    testWidgets('an earlier opt-in is applied at startup', (tester) async {
      final backend = FakeCrashBackend();
      await pumpApp(
        tester,
        prefs: {'crash_reporting_opt_in': true},
        overrides: [crashBackendProvider.overrideWithValue(backend)],
      );
      expect(backend.enabled, isTrue);
    });

    testWidgets('an opt-in is dropped when Firebase is unavailable', (
      tester,
    ) async {
      final backend = FakeCrashBackend(available: false);
      await pumpApp(
        tester,
        prefs: {'crash_reporting_opt_in': true},
        overrides: [crashBackendProvider.overrideWithValue(backend)],
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('crash_reporting_opt_in'), isFalse);
    });
  });

  group('settings switch', () {
    const key = Key('crash-switch');

    Future<FakeCrashBackend> open(
      WidgetTester tester, {
      bool available = true,
      bool optedIn = false,
    }) async {
      final backend = FakeCrashBackend(available: available);
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        prefs: {if (optedIn) 'crash_reporting_opt_in': true},
        overrides: [crashBackendProvider.overrideWithValue(backend)],
      );
      await tester.scrollUntilVisible(
        find.byKey(key),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      return backend;
    }

    bool isOn(WidgetTester tester) => tester
        .widget<Switch>(
          find.descendant(of: find.byKey(key), matching: find.byType(Switch)),
        )
        .value;

    testWidgets('is off until the user turns it on', (tester) async {
      final backend = await open(tester);
      expect(isOn(tester), isFalse);
      expect(backend.enabled, isFalse);
    });

    testWidgets('turning it on starts collection and is remembered', (
      tester,
    ) async {
      final backend = await open(tester);
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
      expect(isOn(tester), isTrue);
      expect(backend.enabled, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('crash_reporting_opt_in'), isTrue);
    });

    testWidgets('turning it off stops collection immediately', (tester) async {
      final backend = await open(tester, optedIn: true);
      expect(backend.enabled, isTrue);
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
      expect(isOn(tester), isFalse);
      expect(backend.enabled, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('crash_reporting_opt_in'), isFalse);
    });

    testWidgets('stays off and explains when Firebase is unavailable', (
      tester,
    ) async {
      final backend = await open(tester, available: false);
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
      expect(isOn(tester), isFalse);
      expect(backend.enabled, isFalse);
      expect(find.textContaining('cannot be turned on'), findsOneWidget);
    });

    testWidgets('the test crash action appears only after opting in', (
      tester,
    ) async {
      final backend = await open(tester);
      expect(find.byKey(const Key('test-crash')), findsNothing);
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('test-crash')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      // Clear of the bottom navigation bar.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('test-crash')));
      expect(backend.testCrashes, 1);
    });
  });
}
