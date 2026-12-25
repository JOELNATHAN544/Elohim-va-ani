import 'dart:math' as math;

import 'package:elohim_vaani/core/theme/app_theme.dart';
import 'package:elohim_vaani/core/theme/highlight_colors.dart';
import 'package:elohim_vaani/core/user_data/user_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _luminance(Color c) => c.computeLuminance();

double contrast(Color a, Color b) {
  final l1 = _luminance(a), l2 = _luminance(b);
  return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
}

void main() {
  for (final entry in {
    Brightness.light: AppTheme.light,
    Brightness.dark: AppTheme.dark,
  }.entries) {
    test(
      'verse text stays readable on every highlight in ${entry.key.name} theme',
      () {
        final text = entry.value.colorScheme.onSurface;
        for (final c in HighlightColor.values) {
          expect(
            contrast(text, highlightBackground(c, entry.key)),
            greaterThanOrEqualTo(4.5),
            reason: c.name,
          );
        }
      },
    );
  }

  test('the colors are distinct from each other', () {
    for (final b in Brightness.values) {
      final all = {
        for (final c in HighlightColor.values) highlightBackground(c, b),
      };
      expect(all, hasLength(HighlightColor.values.length));
    }
  });
}
