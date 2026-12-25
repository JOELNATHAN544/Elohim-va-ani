import 'dart:async';

import 'package:elohim_vaani/features/reminders/notification_service.dart';

class FakeNotificationService implements NotificationService {
  FakeNotificationService({this.permission = true, this.launchPayload});

  bool permission;
  String? launchPayload;
  bool canAsk = true;
  int requests = 0;
  int replaceCalls = 0;
  int cancelCalls = 0;

  /// Makes [replaceSchedule] take this long, to test overlapping syncs.
  Duration replaceDelay = Duration.zero;
  int activeReplaces = 0;
  int maxActiveReplaces = 0;
  List<ScheduledReminder> scheduled = [];
  final _taps = StreamController<String>.broadcast();

  void tap(String payload) => _taps.add(payload);

  @override
  Stream<String> get taps => _taps.stream;

  @override
  Future<bool> requestPermission() async {
    requests++;
    if (canAsk) permission = true;
    return permission;
  }

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Future<void> replaceSchedule(List<ScheduledReminder> reminders) async {
    replaceCalls++;
    activeReplaces++;
    if (activeReplaces > maxActiveReplaces) maxActiveReplaces = activeReplaces;
    if (replaceDelay > Duration.zero) await Future<void>.delayed(replaceDelay);
    scheduled = List.of(reminders);
    activeReplaces--;
  }

  @override
  Future<void> cancelAll() async {
    cancelCalls++;
    scheduled = [];
  }

  @override
  Future<String?> takeLaunchPayload() async {
    final p = launchPayload;
    launchPayload = null;
    return p;
  }
}
