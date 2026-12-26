import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../core/logging/app_log.dart';
import '../../l10n/app_localizations.dart';

/// Strings for notifications, which are built without a [BuildContext].
/// Uses the device language, or English if the app does not support it.
AppLocalizations reminderStrings([String? languageCode]) {
  final locale = languageCode == null
      ? PlatformDispatcher.instance.locale
      : Locale(languageCode);
  return AppLocalizations.delegate.isSupported(locale)
      ? lookupAppLocalizations(locale)
      : lookupAppLocalizations(const Locale('en'));
}

/// A notification ready to be scheduled.
class ScheduledReminder {
  const ScheduledReminder({
    required this.id,
    required this.when,
    required this.title,
    required this.body,
    required this.payload,
  });

  final int id;

  /// Local date and time.
  final DateTime when;
  final String title;
  final String body;

  /// A route such as `/verse/43/3/16`, opened when the notification is tapped.
  final String payload;
}

/// Local (on-device) notifications. An interface so tests can replace the
/// platform plugin.
abstract class NotificationService {
  /// Asks the user for permission to show notifications. True if granted.
  Future<bool> requestPermission();

  /// Whether notifications are currently allowed.
  Future<bool> hasPermission();

  /// Cancels everything and schedules [reminders].
  Future<void> replaceSchedule(List<ScheduledReminder> reminders);

  Future<void> cancelAll();

  /// Payloads of notifications the user taps while the app is running.
  Stream<String> get taps;

  /// Payload of the notification that launched the app, if any. Returns it
  /// only once.
  Future<String?> takeLaunchPayload();
}

class LocalNotificationService implements NotificationService {
  LocalNotificationService();

  static const _channelId = 'daily_verse';

  final _plugin = FlutterLocalNotificationsPlugin();
  final _taps = StreamController<String>.broadcast();
  Future<void>? _initialized;
  bool _launchPayloadTaken = false;

  Future<void> _ensureInitialized() => _initialized ??= _initialize();

  Future<void> _initialize() async {
    tz_data.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (e) {
      // Without the device's zone, reminders would fire at UTC times.
      AppLog.e('Could not read the device time zone', e);
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Permission is asked for explicitly, only when the user turns the
        // reminder on.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null) _taps.add(payload);
      },
    );
  }

  @override
  Stream<String> get taps => _taps.stream;

  @override
  Future<bool> requestPermission() async {
    await _ensureInitialized();
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return await android?.requestNotificationsPermission() ?? false;
      case TargetPlatform.iOS:
        final ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        return await ios?.requestPermissions(alert: true, sound: true) ?? false;
      default:
        return false;
    }
  }

  @override
  Future<bool> hasPermission() async {
    await _ensureInitialized();
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return await android?.areNotificationsEnabled() ?? false;
      case TargetPlatform.iOS:
        final ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        return (await ios?.checkPermissions())?.isEnabled ?? false;
      default:
        return false;
    }
  }

  @override
  Future<void> replaceSchedule(List<ScheduledReminder> reminders) async {
    await _ensureInitialized();
    await _plugin.cancelAll();
    for (final r in reminders) {
      await _plugin.zonedSchedule(
        id: r.id,
        title: r.title,
        body: r.body,
        payload: r.payload,
        scheduledDate: tz.TZDateTime(
          tz.local,
          r.when.year,
          r.when.month,
          r.when.day,
          r.when.hour,
          r.when.minute,
        ),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            reminderStrings().verseOfTheDay,
            channelDescription: reminderStrings().reminderSubtitle,
            styleInformation: BigTextStyleInformation(r.body),
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        // Inexact: delivery may be a few minutes late, but it needs no
        // special "exact alarm" permission.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  @override
  Future<void> cancelAll() async {
    await _ensureInitialized();
    await _plugin.cancelAll();
  }

  @override
  Future<String?> takeLaunchPayload() async {
    if (_launchPayloadTaken) return null;
    _launchPayloadTaken = true;
    await _ensureInitialized();
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp ?? false) {
      return details?.notificationResponse?.payload;
    }
    return null;
  }
}

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => LocalNotificationService(),
);
