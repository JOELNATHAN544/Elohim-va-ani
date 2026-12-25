import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/errors/crash_reporting.dart';
import 'core/errors/error_reporter.dart';
import 'core/settings/settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final backend = FirebaseCrashBackend();
  final reporter = CrashReportingErrorReporter(backend);
  installGlobalErrorHandlers(reporter);
  runApp(
    ProviderScope(
      overrides: [
        crashBackendProvider.overrideWithValue(backend),
        errorReporterProvider.overrideWithValue(reporter),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const ElohimVaaniApp(),
    ),
  );
}
