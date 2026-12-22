import 'dart:ui';

import 'package:elohim_vaani/core/errors/error_reporter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

class _Recorder implements ErrorReporter {
  final reports = <(Object, bool)>[];

  @override
  void report(Object error, StackTrace stack, {bool fatal = false}) =>
      reports.add((error, fatal));
}

void main() {
  late FlutterExceptionHandler? savedFlutter;
  late ErrorCallback? savedPlatform;

  setUp(() {
    savedFlutter = FlutterError.onError;
    savedPlatform = PlatformDispatcher.instance.onError;
  });

  tearDown(() {
    FlutterError.onError = savedFlutter;
    PlatformDispatcher.instance.onError = savedPlatform;
  });

  test('framework errors are forwarded to the reporter', () {
    final recorder = _Recorder();
    installGlobalErrorHandlers(recorder);

    FlutterError.onError!(
      FlutterErrorDetails(exception: StateError('boom'), silent: true),
    );

    expect(recorder.reports.single.$1, isA<StateError>());
    expect(recorder.reports.single.$2, isFalse);
  });

  test('uncaught async errors are forwarded as fatal and handled', () {
    final recorder = _Recorder();
    installGlobalErrorHandlers(recorder);

    final handled = PlatformDispatcher.instance.onError!(
      ArgumentError('x'),
      StackTrace.current,
    );

    expect(handled, isTrue);
    expect(recorder.reports.single.$1, isA<ArgumentError>());
    expect(recorder.reports.single.$2, isTrue);
  });
}
