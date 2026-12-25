import 'package:material_ui/material_ui.dart';

import '../user_data/user_data.dart';

/// Background of a highlighted verse. Light and dark values are separate so
/// the verse text keeps a contrast ratio of at least 4.5:1 in both themes
/// (checked in `test/highlight_colors_test.dart`).
Color highlightBackground(HighlightColor color, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return switch (color) {
    HighlightColor.yellow =>
      dark ? const Color(0xFF5C4F12) : const Color(0xFFFFF1A8),
    HighlightColor.green =>
      dark ? const Color(0xFF1F4A22) : const Color(0xFFC8EBC4),
    HighlightColor.blue =>
      dark ? const Color(0xFF1D4466) : const Color(0xFFC4DFF8),
    HighlightColor.pink =>
      dark ? const Color(0xFF5B2A41) : const Color(0xFFF6CDE0),
  };
}
