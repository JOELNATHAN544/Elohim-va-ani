import 'package:elohim_vaani/core/settings/reading_position.dart';
import 'package:elohim_vaani/core/settings/settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> container([
  Map<String, Object> initial = const {},
]) async {
  SharedPreferences.setMockInitialValues(initial);
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  group('settings', () {
    test('defaults', () async {
      final s = (await container()).read(settingsProvider);
      expect(s.themeMode, ThemeMode.system);
      expect(s.fontScale, 1.0);
      expect(s.translation, 'OEB');
    });

    test('changes persist across a restart', () async {
      final c = await container();
      final n = c.read(settingsProvider.notifier);
      await n.setThemeMode(ThemeMode.dark);
      await n.setFontScale(1.4);
      await n.setTranslation('KJV');

      // A new container reading the same preferences simulates a restart.
      final prefs = await SharedPreferences.getInstance();
      final c2 = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(c2.dispose);
      final s = c2.read(settingsProvider);
      expect(s.themeMode, ThemeMode.dark);
      expect(s.fontScale, 1.4);
      expect(s.translation, 'KJV');
    });

    test('font scale is clamped to the allowed range', () async {
      final c = await container();
      final n = c.read(settingsProvider.notifier);
      await n.setFontScale(9);
      expect(c.read(settingsProvider).fontScale, maxFontScale);
      await n.setFontScale(0.1);
      expect(c.read(settingsProvider).fontScale, minFontScale);
    });

    test('invalid stored values fall back to defaults', () async {
      final c = await container({'theme_mode': 'purple', 'font_scale': 50.0});
      final s = c.read(settingsProvider);
      expect(s.themeMode, ThemeMode.system);
      expect(s.fontScale, maxFontScale);
    });
  });

  group('reading position', () {
    test('is null on first launch', () async {
      expect((await container()).read(readingPositionProvider), isNull);
    });

    test('save and restore', () async {
      final c = await container();
      await c.read(readingPositionProvider.notifier).save(19, 23, 0.5);
      final prefs = await SharedPreferences.getInstance();
      final c2 = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(c2.dispose);
      final p = c2.read(readingPositionProvider)!;
      expect((p.book, p.chapter, p.scrollFraction), (19, 23, 0.5));
    });

    test('an invalid saved position is ignored', () async {
      for (final bad in [
        {'last_book': 67, 'last_chapter': 1},
        {'last_book': 1, 'last_chapter': 51},
        {'last_book': 0, 'last_chapter': 1},
        {'last_book': 1},
      ]) {
        expect((await container(bad)).read(readingPositionProvider), isNull);
      }
    });

    test('an invalid position is not saved', () async {
      final c = await container();
      await c.read(readingPositionProvider.notifier).save(1, 99);
      expect(c.read(readingPositionProvider), isNull);
    });

    test('scroll fraction is clamped', () async {
      final c = await container({
        'last_book': 1,
        'last_chapter': 1,
        'last_scroll': 7.0,
      });
      expect(c.read(readingPositionProvider)!.scrollFraction, 1.0);
    });
  });
}
