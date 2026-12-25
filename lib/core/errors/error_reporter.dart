import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../logging/app_log.dart';

/// Receives every unhandled error. The only implementation logs on the device
/// and sends nothing anywhere (decision 21). A remote reporter can be added
/// later by overriding [errorReporterProvider].
abstract class ErrorReporter {
  void report(Object error, StackTrace stack, {bool fatal = false});
}

class LogErrorReporter implements ErrorReporter {
  const LogErrorReporter();

  @override
  void report(Object error, StackTrace stack, {bool fatal = false}) {
    AppLog.e(fatal ? 'Fatal error' : 'Error', error, stack);
  }
}

final errorReporterProvider = Provider<ErrorReporter>(
  (ref) => const LogErrorReporter(),
);

/// Routes framework errors and uncaught asynchronous errors to [reporter].
///
/// Call once from `main()` before `runApp`.
void installGlobalErrorHandlers(ErrorReporter reporter) {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    reporter.report(details.exception, details.stack ?? StackTrace.empty);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    reporter.report(error, stack, fatal: true);
    return true;
  };
}
