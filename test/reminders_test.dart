import 'package:elohim_vaani/app/router.dart';
import 'package:elohim_vaani/core/clock.dart';
import 'package:elohim_vaani/core/settings/settings.dart';
import 'package:elohim_vaani/features/daily_verse/daily_verse.dart';
import 'package:elohim_vaani/features/reminders/notification_service.dart';
import 'package:elohim_vaani/features/reminders/reminder_plan.dart';
import 'package:elohim_vaani/features/reminders/reminder_scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart'
    show Dialog, ListTile, Scaffold, Switch;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_bible_repository.dart';
import 'helpers/fake_notification_service.dart';
import 'helpers/pump_app.dart';

void main() {
  group('planReminders', () {
    test('starts today when the time is still ahead', () {
      final plan = planReminders(
        now: DateTime(2026, 3, 10, 7, 0),
        hour: 8,
        minute: 30,
      );
      expect(plan.first.when, DateTime(2026, 3, 10, 8, 30));
      expect(plan, hasLength(reminderHorizonDays));
    });

    test('starts tomorrow when the time has passed', () {
      final plan = planReminders(
        now: DateTime(2026, 3, 10, 9, 0),
        hour: 8,
        minute: 30,
      );
      expect(plan.first.when, DateTime(2026, 3, 11, 8, 30));
    });

    test('starts tomorrow when it is exactly the reminder time', () {
      final plan = planReminders(
        now: DateTime(2026, 3, 10, 8, 30),
        hour: 8,
        minute: 30,
      );
      expect(plan.first.when, DateTime(2026, 3, 11, 8, 30));
    });

    test('ids are unique, one per day, and stable between plans', () {
      final a = planReminders(
        now: DateTime(2026, 3, 10, 9),
        hour: 8,
        minute: 0,
      );
      final b = planReminders(
        now: DateTime(2026, 3, 10, 20),
        hour: 6,
        minute: 0,
      );
      expect(a.map((r) => r.id).toSet(), hasLength(a.length));
      expect(b.first.id, a.first.id);
    });

    test('each day carries that day\'s verse', () {
      for (final r in planReminders(
        now: DateTime(2026, 12, 20, 12),
        hour: 8,
        minute: 0,
      )) {
        expect(r.reference, referenceForDate(dateOnly(r.when)));
      }
    });
  });

  group('syncReminders', () {
    final now = DateTime(2026, 3, 10, 9);

    Future<int> run(
      FakeNotificationService service,
      AppSettings settings, {
      FakeBibleRepository? repo,
    }) => syncReminders(
      service: service,
      repository: repo ?? FakeBibleRepository(versesPerChapter: 200),
      settings: settings,
      now: now,
    );

    test('schedules nothing and cancels when disabled', () async {
      final service = FakeNotificationService();
      expect(await run(service, const AppSettings()), 0);
      expect(service.scheduled, isEmpty);
      expect(service.cancelCalls, 1);
      expect(service.replaceCalls, 0);
    });

    test('schedules the window when enabled', () async {
      final service = FakeNotificationService();
      final n = await run(
        service,
        const AppSettings(reminderEnabled: true, reminderHour: 7),
      );
      expect(n, reminderHorizonDays);
      expect(service.scheduled, hasLength(reminderHorizonDays));
      final first = service.scheduled.first;
      expect(first.when, DateTime(2026, 3, 11, 7));
      expect(first.title, 'Verse of the day');
      expect(first.body, contains('OEB Text of'));
      expect(isSafeReminderPayload(first.payload), isTrue);
    });

    test('uses the selected translation', () async {
      final service = FakeNotificationService();
      await run(
        service,
        const AppSettings(reminderEnabled: true, translation: 'KJV'),
        repo: FakeBibleRepository(
          versesPerChapter: 200,
          translationCodes: ['OEB', 'KJV'],
        ),
      );
      expect(service.scheduled.first.body, contains('KJV Text of'));
    });

    test('cancels when permission was revoked', () async {
      final service = FakeNotificationService(permission: false);
      expect(await run(service, const AppSettings(reminderEnabled: true)), 0);
      expect(service.scheduled, isEmpty);
      expect(service.cancelCalls, 1);
    });
  });

  test('payload check accepts only verse links', () {
    expect(isSafeReminderPayload('/verse/43/3/16'), isTrue);
    expect(isSafeReminderPayload('/settings'), isFalse);
    expect(isSafeReminderPayload('https://evil.example/verse/1/1/1'), isFalse);
    expect(isSafeReminderPayload('/verse/1/1/1/../../x'), isFalse);
    expect(isSafeReminderPayload(''), isFalse);
  });

  group('app wiring', () {
    testWidgets('schedules at startup when enabled', (tester) async {
      final service = FakeNotificationService();
      await pumpApp(
        tester,
        repository: FakeBibleRepository(versesPerChapter: 200),
        prefs: {'reminder_enabled': true},
        overrides: [notificationServiceProvider.overrideWithValue(service)],
      );
      expect(service.scheduled, hasLength(reminderHorizonDays));
    });

    testWidgets('does not schedule when disabled', (tester) async {
      final service = FakeNotificationService();
      await pumpApp(
        tester,
        overrides: [notificationServiceProvider.overrideWithValue(service)],
      );
      expect(service.scheduled, isEmpty);
    });

    testWidgets('tops the window up when the app resumes', (tester) async {
      final service = FakeNotificationService();
      await pumpApp(
        tester,
        repository: FakeBibleRepository(versesPerChapter: 200),
        prefs: {'reminder_enabled': true},
        overrides: [notificationServiceProvider.overrideWithValue(service)],
      );
      final before = service.replaceCalls;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(service.replaceCalls, before + 1);
    });

    testWidgets(
      'overlapping changes never run two syncs at once and the last wins',
      (tester) async {
        final service = FakeNotificationService()
          ..replaceDelay = const Duration(milliseconds: 50);
        await pumpApp(
          tester,
          repository: FakeBibleRepository(versesPerChapter: 200),
          prefs: {'reminder_enabled': true, 'reminder_hour': 8},
          overrides: [notificationServiceProvider.overrideWithValue(service)],
        );
        final container = ProviderScope.containerOf(
          tester.element(find.byType(Scaffold).first),
        );
        final settings = container.read(settingsProvider.notifier);
        // Three quick changes while the first sync is still running.
        await settings.setReminderTime(9, 0);
        await settings.setReminderTime(10, 0);
        await settings.setReminderTime(11, 30);
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();

        expect(service.maxActiveReplaces, 1);
        expect(
          service.scheduled.every(
            (r) => r.when.hour == 11 && r.when.minute == 30,
          ),
          isTrue,
        );
      },
    );

    testWidgets('a tap opens that verse', (tester) async {
      final service = FakeNotificationService();
      final router = await pumpApp(
        tester,
        repository: FakeBibleRepository(versesPerChapter: 200),
        overrides: [notificationServiceProvider.overrideWithValue(service)],
      );
      service.tap(AppRoutes.verse(1, 2, 3));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/read/1/2');
      expect(router.state.uri.queryParameters['verse'], '3');
    });

    testWidgets('an unsafe payload is ignored', (tester) async {
      final service = FakeNotificationService();
      final router = await pumpApp(
        tester,
        overrides: [notificationServiceProvider.overrideWithValue(service)],
      );
      final before = router.state.uri.toString();
      service.tap('/settings');
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), before);
    });

    testWidgets('the launch notification opens its verse', (tester) async {
      final service = FakeNotificationService(
        launchPayload: AppRoutes.verse(1, 2, 3),
      );
      final router = await pumpApp(
        tester,
        repository: FakeBibleRepository(versesPerChapter: 200),
        overrides: [notificationServiceProvider.overrideWithValue(service)],
      );
      expect(router.state.uri.queryParameters['verse'], '3');
    });
  });

  group('settings screen', () {
    Future<void> reveal(WidgetTester tester, Key key) async {
      await tester.scrollUntilVisible(
        find.byKey(key),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
    }

    Switch reminderSwitch(WidgetTester tester) => tester.widget<Switch>(
      find.descendant(
        of: find.byKey(const Key('reminder-switch')),
        matching: find.byType(Switch),
      ),
    );

    Future<FakeNotificationService> open(
      WidgetTester tester, {
      bool canAsk = true,
      Map<String, Object> prefs = const {},
    }) async {
      final service = FakeNotificationService(permission: false)
        ..canAsk = canAsk;
      await pumpApp(
        tester,
        location: AppRoutes.settings,
        repository: FakeBibleRepository(versesPerChapter: 200),
        prefs: prefs,
        overrides: [notificationServiceProvider.overrideWithValue(service)],
      );
      return service;
    }

    testWidgets('turning it on asks permission and schedules', (tester) async {
      final service = await open(tester);
      await reveal(tester, const Key('reminder-switch'));
      await tester.tap(find.byKey(const Key('reminder-switch')));
      await tester.pumpAndSettle();
      expect(service.requests, 1);
      expect(service.scheduled, hasLength(reminderHorizonDays));
      expect(reminderSwitch(tester).value, isTrue);
    });

    testWidgets('a refusal leaves it off and explains', (tester) async {
      final service = await open(tester, canAsk: false);
      await reveal(tester, const Key('reminder-switch'));
      await tester.tap(find.byKey(const Key('reminder-switch')));
      await tester.pumpAndSettle();
      expect(service.scheduled, isEmpty);
      expect(
        find.textContaining('Allow them in your phone settings'),
        findsOneWidget,
      );
      expect(reminderSwitch(tester).value, isFalse);
    });

    testWidgets('turning it off cancels the schedule', (tester) async {
      final service = await open(tester, prefs: {'reminder_enabled': true});
      service.permission = true;
      await reveal(tester, const Key('reminder-switch'));
      await tester.tap(find.byKey(const Key('reminder-switch')));
      await tester.pumpAndSettle();
      expect(service.scheduled, isEmpty);
      expect(service.cancelCalls, greaterThan(0));
    });

    testWidgets('the time row is disabled while off', (tester) async {
      await open(tester);
      await reveal(tester, const Key('reminder-time'));
      final tile = tester.widget<ListTile>(
        find.byKey(const Key('reminder-time')),
      );
      expect(tile.enabled, isFalse);
    });

    testWidgets('the time row opens a time picker', (tester) async {
      final service = await open(tester, prefs: {'reminder_enabled': true});
      service.permission = true;
      await reveal(tester, const Key('reminder-time'));
      await tester.tap(find.byKey(const Key('reminder-time')));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
    });

    testWidgets('changing the time reschedules at the new time', (
      tester,
    ) async {
      final service = await open(
        tester,
        prefs: {'reminder_enabled': true, 'reminder_hour': 8},
      );
      service.permission = true;
      final container = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      );
      await container.read(settingsProvider.notifier).setReminderTime(6, 15);
      await tester.pumpAndSettle();
      expect(service.scheduled, isNotEmpty);
      expect(
        service.scheduled.every((r) => r.when.hour == 6 && r.when.minute == 15),
        isTrue,
      );
    });
  });
}
