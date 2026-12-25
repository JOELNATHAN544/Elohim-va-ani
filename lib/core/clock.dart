import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The current time. Tests override this with a controllable clock.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// [d] without its time of day, in the same (local) time zone.
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

class _ResumeObserver with WidgetsBindingObserver {
  _ResumeObserver(this.onResumed);

  final VoidCallback onResumed;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) onResumed();
  }
}

/// Counts how many times the app has come back to the foreground. Listen to
/// it to refresh anything that may have gone stale while the app was away.
class AppResumedNotifier extends Notifier<int> {
  @override
  int build() {
    final observer = _ResumeObserver(() => state = state + 1);
    WidgetsBinding.instance.addObserver(observer);
    ref.onDispose(() => WidgetsBinding.instance.removeObserver(observer));
    return 0;
  }
}

final appResumedProvider = NotifierProvider<AppResumedNotifier, int>(
  AppResumedNotifier.new,
);

/// Today's local date. Changes at local midnight and when the app resumes
/// after the date has changed, so "of the day" screens never go stale.
class TodayNotifier extends Notifier<DateTime> {
  Timer? _timer;

  @override
  DateTime build() {
    ref.onDispose(() => _timer?.cancel());
    ref.listen(appResumedProvider, (_, _) => _refresh());
    final now = ref.read(clockProvider)();
    _scheduleMidnight(now);
    return dateOnly(now);
  }

  void _refresh() {
    final now = ref.read(clockProvider)();
    final today = dateOnly(now);
    if (today != state) state = today;
    _scheduleMidnight(now);
  }

  void _scheduleMidnight(DateTime now) {
    _timer?.cancel();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    // A second of slack so the timer never fires just before midnight.
    _timer = Timer(
      nextMidnight.difference(now) + const Duration(seconds: 1),
      _refresh,
    );
  }
}

final todayProvider = NotifierProvider<TodayNotifier, DateTime>(
  TodayNotifier.new,
);
