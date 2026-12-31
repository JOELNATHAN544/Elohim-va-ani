import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/highlight_colors.dart';
import '../../core/user_data/user_data.dart';
import '../../l10n/context_l10n.dart';

String highlightLabel(AppLocalizations l10n, HighlightColor c) => switch (c) {
  HighlightColor.yellow => l10n.highlightYellow,
  HighlightColor.green => l10n.highlightGreen,
  HighlightColor.blue => l10n.highlightBlue,
  HighlightColor.pink => l10n.highlightPink,
};

/// The bar that replaces Previous/Next while a verse is selected.
class VerseActionBar extends StatelessWidget {
  const VerseActionBar({
    super.key,
    required this.bookmarked,
    required this.highlighted,
    required this.hasNote,
    required this.onBookmark,
    required this.onHighlight,
    required this.onHighlightWords,
    required this.hasWordHighlights,
    required this.onNote,
    required this.onCopy,
    required this.onShare,
    required this.onClose,
    this.onWords,
  });

  final bool bookmarked;
  final bool highlighted;
  final bool hasNote;
  final VoidCallback onBookmark;
  final VoidCallback onHighlight;
  final VoidCallback onHighlightWords;
  final bool hasWordHighlights;
  final VoidCallback onNote;
  final VoidCallback? onCopy;
  final VoidCallback? onShare;
  final VoidCallback onClose;

  /// Opens the Hebrew word study; null for texts that are not Hebrew.
  final VoidCallback? onWords;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget action(
      IconData icon,
      String label,
      VoidCallback? onTap, {
      bool on = false,
    }) {
      return TextButton.icon(
        onPressed: onTap,
        icon: Icon(icon),
        label: Text(label),
        style: on
            ? TextButton.styleFrom(
                backgroundColor: Theme.of(context)
                    .colorScheme
                    .secondaryContainer,
              )
            : null,
      );
    }

    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        // Wraps onto a second line at large text sizes instead of overflowing.
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Wrap(
                children: [
                  action(
                    bookmarked ? Icons.bookmark : Icons.bookmark_border,
                    bookmarked ? l10n.removeBookmark : l10n.bookmark,
                    onBookmark,
                    on: bookmarked,
                  ),
                  action(
                    Icons.format_color_fill,
                    l10n.highlight,
                    onHighlight,
                    on: highlighted,
                  ),
                  action(
                    Icons.border_color,
                    l10n.highlightWords,
                    onHighlightWords,
                    on: hasWordHighlights,
                  ),
                  action(
                    Icons.sticky_note_2_outlined,
                    l10n.note,
                    onNote,
                    on: hasNote,
                  ),
                  action(Icons.copy, l10n.copy, onCopy),
                  action(Icons.share, l10n.share, onShare),
                  if (onWords != null)
                    action(Icons.translate, l10n.wordStudy, onWords),
                ],
              ),
            ),
            IconButton(
              onPressed: onClose,
              icon: const Icon(Icons.close),
              tooltip: l10n.clearSelection,
            ),
          ],
        ),
      ),
    );
  }
}

class HighlightChoice {
  const HighlightChoice.color(HighlightColor this.color) : remove = false;
  const HighlightChoice.remove() : color = null, remove = true;

  final HighlightColor? color;
  final bool remove;
}

/// Asks which color to highlight with. Choosing the color a verse already
/// has, or "Remove highlight", takes the highlight off.
Future<HighlightChoice?> showHighlightPicker(
  BuildContext context, {
  HighlightColor? current,
}) {
  return showModalBottomSheet<HighlightChoice>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      final l10n = context.l10n;
      final brightness = Theme.of(context).brightness;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  for (final c in HighlightColor.values)
                    Semantics(
                      button: true,
                      selected: c == current,
                      label: highlightLabel(l10n, c),
                      excludeSemantics: true,
                      child: InkResponse(
                        onTap: () =>
                            Navigator.of(context).pop(HighlightChoice.color(c)),
                        radius: 32,
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: highlightBackground(c, brightness),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Theme.of(context).colorScheme.outline,
                              width: c == current ? 3 : 1,
                            ),
                          ),
                          child: c == current ? const Icon(Icons.check) : null,
                        ),
                      ),
                    ),
                ],
              ),
              if (current != null)
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).pop(const HighlightChoice.remove()),
                  child: Text(l10n.removeHighlight),
                ),
            ],
          ),
        ),
      );
    },
  );
}
