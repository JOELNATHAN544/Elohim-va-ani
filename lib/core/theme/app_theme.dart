import 'package:material_ui/material_ui.dart';

/// Brand seed color. Both themes are generated from it.
const Color appSeedColor = Color(0xFF1F3A5F);

/// Font family bundled in `assets/fonts` (Noto Serif, SIL Open Font License).
const String readingFontFamily = 'NotoSerif';

/// Font for Hebrew text: it draws the vowel points and cantillation marks.
const String hebrewFontFamily = 'NotoSerifHebrew';

/// Spacing scale. Use these instead of hard-coded numbers in feature code.
class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;

  /// Padding around a screen's content. Directional so it works in RTL.
  static const EdgeInsetsDirectional screen = EdgeInsetsDirectional.all(md);
}

/// App-specific text styles that are not part of Material's [TextTheme].
///
/// Verse text is set in a serif face for comfortable long reading; the rest
/// of the UI keeps the platform sans-serif.
@immutable
class AppTextStyles extends ThemeExtension<AppTextStyles> {
  const AppTextStyles({required this.verse, required this.verseNumber});

  /// Body text of a verse in the reader.
  final TextStyle verse;

  /// The small bold number before a verse.
  final TextStyle verseNumber;

  static AppTextStyles of(BuildContext context) =>
      Theme.of(context).extension<AppTextStyles>()!;

  @override
  AppTextStyles copyWith({TextStyle? verse, TextStyle? verseNumber}) =>
      AppTextStyles(
        verse: verse ?? this.verse,
        verseNumber: verseNumber ?? this.verseNumber,
      );

  @override
  AppTextStyles lerp(ThemeExtension<AppTextStyles>? other, double t) {
    if (other is! AppTextStyles) return this;
    return AppTextStyles(
      verse: TextStyle.lerp(verse, other.verse, t)!,
      verseNumber: TextStyle.lerp(verseNumber, other.verseNumber, t)!,
    );
  }
}

/// Light and dark themes for the whole app.
class AppTheme {
  const AppTheme._();

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: appSeedColor,
      brightness: brightness,
    );
    final verse = TextStyle(
      fontFamily: readingFontFamily,
      fontSize: 18,
      height: 1.6,
      color: scheme.onSurface,
    );
    final verseNumber = verse.copyWith(
      fontSize: 12,
      height: 1,
      color: scheme.primary,
      fontWeight: FontWeight.w700,
      fontVariations: const [FontVariation('wght', 700)],
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        scrolledUnderElevation: 1,
      ),
      extensions: [AppTextStyles(verse: verse, verseNumber: verseNumber)],
    );
  }
}
