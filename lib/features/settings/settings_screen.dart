import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Placeholder. Real settings (font size, theme, translation, reminders) are
/// tracked in the settings and notification issues.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: const Center(
        child: Padding(
          padding: AppSpacing.screen,
          child: Text(
            "Elohim va'ani\nSettings are coming soon.",
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
