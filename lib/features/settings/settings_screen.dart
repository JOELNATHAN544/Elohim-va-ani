import 'package:go_router/go_router.dart';

import '../../app/router.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/languages.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/context_l10n.dart';
import '../reminders/notification_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final translations = ref.watch(translationsProvider).valueOrNull;
    final styles = AppTextStyles.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.settings)),
      body: ListView(
        padding: AppSpacing.screen,
        children: [
          _Heading(context.l10n.appearance),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text(context.l10n.themeSystem),
                icon: const Icon(Icons.brightness_auto),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text(context.l10n.themeLight),
                icon: const Icon(Icons.light_mode),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text(context.l10n.themeDark),
                icon: const Icon(Icons.dark_mode),
              ),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (s) => notifier.setThemeMode(s.first),
          ),
          const SizedBox(height: AppSpacing.lg),
          _Heading(context.l10n.textSize),
          Slider(
            value: settings.fontScale,
            min: minFontScale,
            max: maxFontScale,
            divisions: 8,
            label: '${(settings.fontScale * 100).round()}%',
            semanticFormatterCallback: (v) =>
                context.l10n.textSizePercent((v * 100).round()),
            onChanged: notifier.setFontScale,
          ),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              context.l10n.fontPreview,
              key: const Key('font-preview'),
              style: styles.verse.copyWith(
                fontSize: styles.verse.fontSize! * settings.fontScale,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _Heading(context.l10n.translationSection),
          const SizedBox(height: AppSpacing.sm),
          RadioGroup<String>(
            groupValue: settings.translation,
            onChanged: (code) {
              if (code != null) notifier.setTranslation(code);
            },
            child: Column(
              children: [
                for (final (language, codes) in groupByLanguage(
                  translations ?? [settings.translation],
                )) ...[
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AppSpacing.md,
                      AppSpacing.sm,
                      AppSpacing.md,
                      0,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        language.nativeName,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                  for (final code in codes)
                    RadioListTile<String>(
                      value: code,
                      title: Text(translationName(code)),
                      subtitle: Text(code),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _Heading(context.l10n.language),
          const SizedBox(height: AppSpacing.sm),
          RadioGroup<String?>(
            groupValue: settings.languageCode,
            onChanged: notifier.setLanguage,
            child: Column(
              children: [
                RadioListTile<String?>(
                  key: const Key('language-system'),
                  value: null,
                  title: Text(context.l10n.languageSystem),
                ),
                for (final language in BibleLanguage.menuLanguages)
                  RadioListTile<String?>(
                    key: Key('language-${language.name}'),
                    value: language.name,
                    title: Text(language.nativeName),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              0,
            ),
            child: Text(
              context.l10n.languageHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _Heading(context.l10n.dailyVerseSection),
          SwitchListTile(
            key: const Key('background-switch'),
            value: settings.verseBackground,
            onChanged: ref.read(settingsProvider.notifier).setVerseBackground,
            title: Text(context.l10n.verseBackground),
            subtitle: Text(context.l10n.verseBackgroundSubtitle),
          ),
          SwitchListTile(
            key: const Key('reminder-switch'),
            value: settings.reminderEnabled,
            onChanged: (on) => _toggleReminder(context, ref, on),
            title: Text(context.l10n.reminderTitle),
            subtitle: Text(context.l10n.reminderSubtitle),
          ),
          ListTile(
            key: const Key('reminder-time'),
            enabled: settings.reminderEnabled,
            title: Text(context.l10n.reminderTime),
            subtitle: Text(
              TimeOfDay(
                hour: settings.reminderHour,
                minute: settings.reminderMinute,
              ).format(context),
            ),
            trailing: const Icon(Icons.schedule),
            onTap: () => _pickTime(context, ref),
          ),
          const SizedBox(height: AppSpacing.lg),
          _Heading(context.l10n.aboutSection),
          ListTile(
            key: const Key('credits-tile'),
            title: Text(context.l10n.credits),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(AppRoutes.credits),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleReminder(
    BuildContext context,
    WidgetRef ref,
    bool on,
  ) async {
    final notifier = ref.read(settingsProvider.notifier);
    if (!on) {
      await notifier.setReminderEnabled(false);
      return;
    }
    final granted = await ref
        .read(notificationServiceProvider)
        .requestPermission();
    if (granted) {
      await notifier.setReminderEnabled(true);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.reminderDenied)));
    }
  }

  Future<void> _pickTime(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsProvider);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: settings.reminderHour,
        minute: settings.reminderMinute,
      ),
    );
    if (picked != null) {
      await ref
          .read(settingsProvider.notifier)
          .setReminderTime(picked.hour, picked.minute);
    }
  }
}

/// A section heading that screen readers can jump between.
class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}
