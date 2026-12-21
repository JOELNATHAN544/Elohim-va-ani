import 'package:elohim_vaani/core/errors/crash_reporting.dart';

class FakeCrashBackend implements CrashBackend {
  FakeCrashBackend({this.available = true});

  /// False pretends the build has no Firebase project.
  bool available;
  bool enabled = false;
  final enableCalls = <bool>[];
  final recorded = <(Object, bool)>[];
  int testCrashes = 0;

  @override
  Future<bool> setEnabled(bool value) async {
    enableCalls.add(value);
    enabled = value && available;
    return enabled;
  }

  @override
  void record(Object error, StackTrace stack, {required bool fatal}) {
    if (enabled) recorded.add((error, fatal));
  }

  @override
  Future<void> testCrash() async => testCrashes++;
}
