import 'package:flutter/foundation.dart';

/// Minimal logger.
///
/// Prints only in debug and profile builds, and is silent in release builds,
/// so a shipped app never writes to the console.
///
/// **Never log private data**: note text, tokens, e-mail addresses or anything
/// the user typed. Log identifiers and error types instead.
class AppLog {
  const AppLog._();

  static void d(String message) => _print('D', message);
  static void i(String message) => _print('I', message);
  static void e(String message, [Object? error, StackTrace? stack]) {
    _print('E', error == null ? message : '$message: ${error.runtimeType}');
    if (stack != null) _print('E', stack.toString());
  }

  static void _print(String level, String message) {
    if (kReleaseMode) return;
    debugPrint('[$level] $message');
  }
}
