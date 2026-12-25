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
    this.reminderEnabled = false,
    this.reminderHour = 8,
    this.reminderMinute = 0,
    this.crashReportingOptIn = false,
    this.verseBackground = true,
  });

  final ThemeMode themeMode;

  /// Multiplier applied to verse text. 1.0 is the default size.
  final double fontScale;

  /// Translation code, e.g. `OEB`.
  final String translation;

  /// Whether the daily verse notification is on.
  final bool reminderEnabled;

  /// Local time of day for the reminder.
  final int reminderHour;
  final int reminderMinute;

  /// The user agreed to send anonymous crash reports. Off until they opt in.
  final bool crashReportingOptIn;

  /// Show a picture behind the verse of the day (and on shared images).
  final bool verseBackground;

  AppSettings copyWith({
    ThemeMode? themeMode,
    double? fontScale,
    String? translation,
    bool? reminderEnabled,
    int? reminderHour,
    int? reminderMinute,
    bool? crashReportingOptIn,
    bool? verseBackground,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    fontScale: fontScale ?? this.fontScale,
    translation: translation ?? this.translation,
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    reminderHour: reminderHour ?? this.reminderHour,
    reminderMinute: reminderMinute ?? this.reminderMinute,
    crashReportingOptIn: crashReportingOptIn ?? this.crashReportingOptIn,
    verseBackground: verseBackground ?? this.verseBackground,
  );
}

class SettingsNotifier extends Notifier<AppSettings> {
  static const _themeKey = 'theme_mode';
  static const _fontKey = 'font_scale';
  static const _translationKey = 'translation';
  static const _reminderEnabledKey = 'reminder_enabled';
  static const _reminderHourKey = 'reminder_hour';
  static const _reminderMinuteKey = 'reminder_minute';
  static const _crashOptInKey = 'crash_reporting_opt_in';
  static const _verseBackgroundKey = 'verse_background';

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
      reminderEnabled: prefs.getBool(_reminderEnabledKey) ?? false,
      reminderHour: (prefs.getInt(_reminderHourKey) ?? 8).clamp(0, 23),
      reminderMinute: (prefs.getInt(_reminderMinuteKey) ?? 0).clamp(0, 59),
      crashReportingOptIn: prefs.getBool(_crashOptInKey) ?? false,
      verseBackground: prefs.getBool(_verseBackgroundKey) ?? true,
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

  Future<void> setReminderEnabled(bool enabled) async {
    state = state.copyWith(reminderEnabled: enabled);
    await _prefs.setBool(_reminderEnabledKey, enabled);
  }

  Future<void> setVerseBackground(bool on) async {
    state = state.copyWith(verseBackground: on);
    await _prefs.setBool(_verseBackgroundKey, on);
  }

  Future<void> setCrashReportingOptIn(bool optedIn) async {
    state = state.copyWith(crashReportingOptIn: optedIn);
    await _prefs.setBool(_crashOptInKey, optedIn);
  }

  Future<void> setReminderTime(int hour, int minute) async {
    final h = hour.clamp(0, 23);
    final m = minute.clamp(0, 59);
    state = state.copyWith(reminderHour: h, reminderMinute: m);
    await _prefs.setInt(_reminderHourKey, h);
    await _prefs.setInt(_reminderMinuteKey, m);
  }

  Future<void> setTranslation(String code) async {
    state = state.copyWith(translation: code);
    await _prefs.setString(_translationKey, code);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);
