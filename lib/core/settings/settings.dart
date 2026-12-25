import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../providers.dart';

/// Preferences are loaded once in `main()` and injected here, so reading a
/// setting is synchronous everywhere else.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) =>
      throw UnimplementedError('Override sharedPreferencesProvider in main().'),
);

/// Allowed range for the reading text scale.
const double minFontScale = 0.8;
const double maxFontScale = 1.6;

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.fontScale = 1.0,
    this.translation = defaultTranslation,
  });

  final ThemeMode themeMode;

  /// Multiplier applied to verse text. 1.0 is the default size.
  final double fontScale;

  /// Translation code, e.g. `OEB`.
  final String translation;

  AppSettings copyWith({
    ThemeMode? themeMode,
    double? fontScale,
    String? translation,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    fontScale: fontScale ?? this.fontScale,
    translation: translation ?? this.translation,
  );
}

class SettingsNotifier extends Notifier<AppSettings> {
  static const _themeKey = 'theme_mode';
  static const _fontKey = 'font_scale';
  static const _translationKey = 'translation';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  AppSettings build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final theme = ThemeMode.values.asNameMap()[prefs.getString(_themeKey)];
    final font = prefs.getDouble(_fontKey);
    return AppSettings(
      themeMode: theme ?? ThemeMode.system,
      fontScale: (font ?? 1.0).clamp(minFontScale, maxFontScale),
      translation: prefs.getString(_translationKey) ?? defaultTranslation,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _prefs.setString(_themeKey, mode.name);
  }

  Future<void> setFontScale(double scale) async {
    final clamped = scale.clamp(minFontScale, maxFontScale);
    state = state.copyWith(fontScale: clamped);
    await _prefs.setDouble(_fontKey, clamped);
  }

  Future<void> setTranslation(String code) async {
    state = state.copyWith(translation: code);
    await _prefs.setString(_translationKey, code);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);
