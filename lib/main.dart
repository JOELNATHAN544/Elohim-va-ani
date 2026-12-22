import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/errors/error_reporter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  const reporter = LogErrorReporter();
  installGlobalErrorHandlers(reporter);
  runApp(
    ProviderScope(
      overrides: [errorReporterProvider.overrideWithValue(reporter)],
      child: const ElohimVaaniApp(),
    ),
  );
}
