import '../../core/clock.dart';
import '../daily_verse/daily_verse.dart';
import '../daily_verse/verse_list.dart';

/// How many days ahead notifications are scheduled. iOS allows at most 64
/// pending local notifications, so this stays well below that. The window is
/// rebuilt every time the app opens, so it never runs dry for regular users.
const int reminderHorizonDays = 30;

/// One day's reminder, before its text is loaded.
class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.when,
    required this.reference,
  });

  /// Stable per calendar date, so rescheduling replaces rather than duplicates.
  final int id;

  /// Local date and time the notification should appear.
  final DateTime when;

  final DailyReference reference;
}

/// The notification id for [date]: the number of days since 1970-01-01.
int reminderIdFor(DateTime date) => DateTime.utc(
  date.year,
  date.month,
  date.day,
).difference(DateTime.utc(1970)).inDays;

/// The reminders to schedule, one per day at [hour]:[minute] local time.
///
/// Starts today if that time is still ahead of [now], otherwise tomorrow.
List<PlannedReminder> planReminders({
  required DateTime now,
  required int hour,
  required int minute,
  int days = reminderHorizonDays,
}) {
  final today = dateOnly(now);
  final todayAt = DateTime(today.year, today.month, today.day, hour, minute);
  final firstOffset = todayAt.isAfter(now) ? 0 : 1;
  return [
    for (var i = 0; i < days; i++)
      () {
        final day = DateTime(
          today.year,
          today.month,
          today.day + firstOffset + i,
        );
        return PlannedReminder(
          id: reminderIdFor(day),
          when: DateTime(day.year, day.month, day.day, hour, minute),
          reference: referenceForDate(day),
        );
      }(),
  ];
}
