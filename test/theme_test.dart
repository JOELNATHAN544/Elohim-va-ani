import 'dart:math' as math;

import 'package:elohim_vaani/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final entry in {
    'light': AppTheme.light,
    'dark': AppTheme.dark,
  }.entries) {
    group('${entry.key} theme', () {
      final theme = entry.value;
      final scheme = theme.colorScheme;

      test('text colors meet WCAG AA (4.5:1)', () {
        expect(
          contrast(scheme.onSurface, scheme.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(scheme.onPrimary, scheme.primary),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(scheme.onError, scheme.error),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(scheme.onSecondaryContainer, scheme.secondaryContainer),
          greaterThanOrEqualTo(4.5),
        );
        // Verse numbers are drawn in the primary color on the surface.
        expect(
          contrast(scheme.primary, scheme.surface),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('has the reading text styles', () {
        final styles = theme.extension<AppTextStyles>()!;
        expect(styles.verse.fontFamily, readingFontFamily);
        expect(styles.verse.color, scheme.onSurface);
        expect(styles.verseNumber.fontSize, lessThan(styles.verse.fontSize!));
      });
    });
  }

  test('themes differ in brightness', () {
    expect(AppTheme.light.brightness, Brightness.light);
    expect(AppTheme.dark.brightness, Brightness.dark);
  });
}
