import '../../core/data/languages.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router.dart';
import '../../core/clock.dart';
import '../../core/data/bible_repository.dart';
import '../../core/logging/app_log.dart';
import '../../core/providers.dart';
import '../../core/settings/settings.dart';
import '../daily_verse/daily_verse.dart';
import 'notification_service.dart';
import 'reminder_plan.dart';

/// Brings the scheduled notifications in line with the settings.
///
/// Returns how many reminders are now scheduled.
Future<int> syncReminders({
  required NotificationService service,
  required BibleRepository repository,
  required AppSettings settings,
  required DateTime now,
}) async {
  if (!settings.reminderEnabled) {
    await service.cancelAll();
    return 0;
  }
  if (!await service.hasPermission()) {
    // The user revoked permission in system settings. Keep the switch as it
    // is, so it works again as soon as they allow notifications.
    await service.cancelAll();
    return 0;
  }
  final l10n = reminderStrings(settings.languageCode);
  final reminders = <ScheduledReminder>[];
  for (final planned in planReminders(
    now: now,
    hour: settings.reminderHour,
    minute: settings.reminderMinute,
  )) {
    final passage = await loadPassage(
      repository,
      planned.reference,
      translationOrFallback(settings.translation, defaultTranslation),
    );
    if (passage == null) continue;
    reminders.add(
      ScheduledReminder(
        id: planned.id,
        when: planned.when,
        title: l10n.verseOfTheDay,
        body: passage.shareText,
        payload: AppRoutes.verse(
          planned.reference.book,
          planned.reference.chapter,
          planned.reference.firstVerse,
        ),
      ),
    );
  }
  await service.replaceSchedule(reminders);
  return reminders.length;
}

/// Only in-app verse links may be opened from a notification.
bool isSafeReminderPayload(String payload) =>
    RegExp(r'^/verse/\d+/\d+/\d+$').hasMatch(payload);

/// Keeps notifications scheduled and opens the verse when one is tapped.
///
/// Watch this once, from the root widget. It reschedules when the reminder
/// settings or the translation change, when the date changes, and whenever the
/// app comes back to the foreground, which also tops the 30 day window up.
final reminderBootstrapProvider = Provider<void>((ref) {
  final service = ref.watch(notificationServiceProvider);
  var requested = 0;
  var queue = Future<void>.value();

  /// Syncs run one at a time, so two of them never interleave their calls to
  /// the notification plugin. A sync that has not started yet when a newer one
  /// is requested is skipped, and the newer one reads the latest settings, so
  /// the last change always wins.
  Future<void> sync() {
    final mine = ++requested;
    return queue = queue.then((_) async {
      if (mine != requested) return;
      try {
        final repository = await ref.read(bibleRepositoryProvider.future);
        await syncReminders(
          service: service,
          repository: repository,
          settings: ref.read(settingsProvider),
          now: ref.read(clockProvider)(),
        );
      } catch (e, st) {
        AppLog.e('Could not update reminders', e, st);
      }
    });
  }

  void open(String payload) {
    if (!isSafeReminderPayload(payload)) return;
    ref.read(routerProvider).go(payload);
  }

  ref.listen(
    settingsProvider.select(
      (s) =>
          (s.reminderEnabled, s.reminderHour, s.reminderMinute, s.translation),
    ),
    (_, _) => sync(),
  );
  ref.listen(appResumedProvider, (_, _) => sync());
  ref.listen(todayProvider, (_, _) => sync());

  final subscription = service.taps.listen(open);
  ref.onDispose(subscription.cancel);

  unawaited(sync());
  unawaited(
    service
        .takeLaunchPayload()
        .then((payload) {
          if (payload != null) open(payload);
        })
        .catchError((Object e) => AppLog.e('Could not read launch payload', e)),
  );
});
