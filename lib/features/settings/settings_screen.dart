import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../reminders/notification_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final translations = ref.watch(translationsProvider).valueOrNull;
    final styles = AppTextStyles.of(context);
    final heading = Theme.of(context).textTheme.titleMedium;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: AppSpacing.screen,
        children: [
          Text('Appearance', style: heading),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text('System'),
                icon: Icon(Icons.brightness_auto),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text('Light'),
                icon: Icon(Icons.light_mode),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text('Dark'),
                icon: Icon(Icons.dark_mode),
              ),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (s) => notifier.setThemeMode(s.first),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Text size', style: heading),
          Slider(
            value: settings.fontScale,
            min: minFontScale,
            max: maxFontScale,
            divisions: 8,
            label: '${(settings.fontScale * 100).round()}%',
            semanticFormatterCallback: (v) => '${(v * 100).round()} percent',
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
              'In the beginning God created the heavens and the earth.',
              key: const Key('font-preview'),
              style: styles.verse.copyWith(
                fontSize: styles.verse.fontSize! * settings.fontScale,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Translation', style: heading),
          const SizedBox(height: AppSpacing.sm),
          RadioGroup<String>(
            groupValue: settings.translation,
            onChanged: (code) {
              if (code != null) notifier.setTranslation(code);
            },
            child: Column(
              children: [
                for (final code in translations ?? [settings.translation])
                  RadioListTile<String>(
                    value: code,
                    title: Text(translationName(code)),
                    subtitle: Text(code),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Daily verse', style: heading),
          SwitchListTile(
            key: const Key('reminder-switch'),
            value: settings.reminderEnabled,
            onChanged: (on) => _toggleReminder(context, ref, on),
            title: const Text('Daily verse reminder'),
            subtitle: const Text('A notification with the verse of the day.'),
          ),
          ListTile(
            key: const Key('reminder-time'),
            enabled: settings.reminderEnabled,
            title: const Text('Reminder time'),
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
          Text('Coming soon', style: heading),
          const SwitchListTile(
            value: false,
            onChanged: null,
            title: Text('Share crash reports'),
            subtitle: Text('Planned: opt-in and anonymous.'),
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Notifications are turned off for this app. '
            'Allow them in your phone settings to get the reminder.',
          ),
        ),
      );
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
