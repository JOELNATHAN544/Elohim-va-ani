import '../../core/data/languages.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/backgrounds/verse_backgrounds.dart';
import '../../core/theme/app_theme.dart';

/// Looks a verse card can have. [picture] is the daily picture; the others
/// are plain colors.
enum CardStyle { picture, navy, paper, teal }

enum CardSize {
  square(1),
  story(9 / 16);

  const CardSize(this.aspect);

  /// Width divided by height.
  final double aspect;
}

/// A verse on a picture or a plain color. Used on the daily verse screen
/// and, drawn off the same widget, as the image people share.
class VerseCard extends StatelessWidget {
  const VerseCard({
    super.key,
    required this.text,
    this.reference,
    this.style = CardStyle.picture,
    this.background,
    this.aspectRatio,
    this.textScale = 1,
  });

  final String text;

  /// Shown under the verse when set, for example `John 3:16 (BSB)`.
  final String? reference;
  final CardStyle style;

  /// The picture to draw when [style] is [CardStyle.picture].
  final VerseBackground? background;

  /// A fixed shape for the shared image. The text shrinks to fit, so even a
  /// long passage fits. When null the card grows with its text.
  final double? aspectRatio;

  /// Multiplies the verse font size (the reading size from Settings).
  final double textScale;

  static const _plain = {
    CardStyle.navy: (Color(0xFF1F3A5F), Color(0xFFF3F6FB)),
    CardStyle.paper: (Color(0xFFF3EAD6), Color(0xFF2B2418)),
    CardStyle.teal: (Color(0xFF1F5566), Color(0xFFF3F6FB)),
  };

  @override
  Widget build(BuildContext context) {
    final styles = AppTextStyles.of(context);
    final onPicture = style == CardStyle.picture;
    final ink = onPicture ? const Color(0xFFFFFFFF) : _plain[style]!.$2;

    Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          textDirection: startsWithHebrew(text) ? TextDirection.rtl : null,
          style: styles.verse.copyWith(
            fontFamily: startsWithHebrew(text) ? hebrewFontFamily : null,
            fontSize: 22 * textScale,
            color: ink,
            height: 1.5,
          ),
        ),
        if (reference != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            reference!,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: ink,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ],
    );

    if (onPicture) {
      // A darkened panel keeps the text readable on any picture.
      content = DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0x8A141822),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0x47FFFFFF)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: content,
        ),
      );
    }

    final padded = Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: content,
    );
    final Widget body = aspectRatio == null
        ? padded
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(width: 320, child: padded),
          );

    final picture = onPicture ? (background ?? verseBackgrounds.first) : null;
    final photo = picture?.photo;
    final decorated = Stack(
      fit: StackFit.passthrough,
      children: [
        if (photo != null)
          // A photograph, scaled to cover the card whatever its shape.
          Positioned.fill(
            child: Image(
              image: photo,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) =>
                  const ColoredBox(color: Color(0xFF1F3A5F)),
            ),
          )
        else if (picture != null)
          Positioned.fill(
            child: CustomPaint(painter: VerseBackgroundPainter(picture)),
          ),
        Container(
          color: onPicture ? null : _plain[style]!.$1,
          alignment: Alignment.center,
          child: body,
        ),
      ],
    );

    final card = ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: decorated,
    );
    return aspectRatio == null
        ? card
        : AspectRatio(aspectRatio: aspectRatio!, child: card);
  }
}
