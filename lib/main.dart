import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/errors/error_reporter.dart';
import 'core/providers.dart';
import 'core/settings/settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  const reporter = LogErrorReporter();
  installGlobalErrorHandlers(reporter);
  runApp(
    ProviderScope(
      retry: noAutomaticRetry,
      overrides: [
        errorReporterProvider.overrideWithValue(reporter),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const ElohimVaaniApp(),
    ),
  );
}
