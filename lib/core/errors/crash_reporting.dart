import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../logging/app_log.dart';
import '../settings/settings.dart';
import 'error_reporter.dart';

/// Where crash reports go. An interface so tests (and builds without a
/// Firebase project) never touch the real service.
///
/// **Privacy rules:** no user id, e-mail or notes are ever attached, and
/// nothing is sent unless [setEnabled] was called with true.
abstract class CrashBackend {
  /// Turns collection on or off. Turning it on starts Firebase if needed.
  /// Returns whether collection is now on: false when [enabled] is false,
  /// or when this build has no Firebase project to send to.
  Future<bool> setEnabled(bool enabled);

  /// Sends [error] if collection is on; does nothing otherwise.
  void record(Object error, StackTrace stack, {required bool fatal});

  /// Throws a deliberate crash so a tester can see it in the dashboard.
  /// Only offered in debug builds.
  Future<void> testCrash();
}

class FirebaseCrashBackend implements CrashBackend {
  bool _enabled = false;

  @override
  Future<bool> setEnabled(bool enabled) async {
    if (!enabled) {
      _enabled = false;
      // Only talk to Firebase if it was ever started.
      if (Firebase.apps.isNotEmpty) {
        await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
          false,
        );
      }
      return false;
    }
    try {
      if (Firebase.apps.isEmpty) {
        // Reads google-services.json / GoogleService-Info.plist. Throws when
        // the build was made without them.
        await Firebase.initializeApp();
      }
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
      _enabled = true;
      return true;
    } catch (e) {
      AppLog.e('Crash reporting is not available in this build', e);
      _enabled = false;
      return false;
    }
  }

  @override
  void record(Object error, StackTrace stack, {required bool fatal}) {
    if (!_enabled) return;
    // Not awaited: reporting must never block or throw into the app.
    FirebaseCrashlytics.instance
        .recordError(error, stack, fatal: fatal)
        .catchError((Object e) => AppLog.e('Could not record crash', e));
  }

  @override
  Future<void> testCrash() async {
    if (_enabled) FirebaseCrashlytics.instance.crash();
  }
}

final crashBackendProvider = Provider<CrashBackend>(
  (ref) => FirebaseCrashBackend(),
);

/// Logs every error and also hands it to [backend], which drops it unless
/// the user opted in.
class CrashReportingErrorReporter implements ErrorReporter {
  const CrashReportingErrorReporter(this.backend);

  final CrashBackend backend;

  @override
  void report(Object error, StackTrace stack, {bool fatal = false}) {
    const LogErrorReporter().report(error, stack, fatal: fatal);
    try {
      backend.record(error, stack, fatal: fatal);
    } catch (_) {
      // A broken reporter must not cause another error.
    }
  }
}

/// Keeps the backend in line with the "Share crash reports" setting: at
/// startup, and whenever the user changes it. Watch once, from the root.
final crashReportingBootstrapProvider = Provider<void>((ref) {
  final backend = ref.watch(crashBackendProvider);

  Future<void> apply(bool optedIn) async {
    final on = await backend.setEnabled(optedIn);
    if (optedIn && !on) {
      // Firebase cannot start (no project in this build). Do not pretend.
      await ref.read(settingsProvider.notifier).setCrashReportingOptIn(false);
    }
  }

  ref.listen(
    settingsProvider.select((s) => s.crashReportingOptIn),
    (_, optedIn) => apply(optedIn),
  );
  apply(ref.read(settingsProvider).crashReportingOptIn);
});
