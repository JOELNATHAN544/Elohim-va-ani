import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/settings/settings.dart';
import '../l10n/context_l10n.dart';
import '../core/theme/app_theme.dart';
import '../features/reminders/reminder_scheduler.dart';
import 'router.dart';

class ElohimVaaniApp extends ConsumerWidget {
  const ElohimVaaniApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(reminderBootstrapProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appName,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: ref.watch(
        settingsProvider.select(
          (s) => s.languageCode == null ? null : Locale(s.languageCode!),
        ),
      ),
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(settingsProvider.select((s) => s.themeMode)),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
