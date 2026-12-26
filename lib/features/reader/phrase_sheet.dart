import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/verse.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/highlight_colors.dart';
import '../../core/user_data/phrase_anchor.dart';
import '../../core/user_data/providers.dart';
import '../../core/user_data/user_data.dart';
import '../../l10n/context_l10n.dart';
import 'verse_actions.dart';

/// Lets the reader choose words inside one verse and highlight them.
/// Select with the phone's own text selection (touch and hold a word, then
/// drag the handles), then tap a color.
Future<void> showPhraseSheet(
  BuildContext context, {
  required Verse verse,
  required TextStyle style,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => PhraseSheet(verse: verse, style: style),
  );
}

/// The words between [selection]'s ends, without the spaces around them, as
/// `(start, end)`; null if nothing but spaces is selected.
(int, int)? trimmedRange(String text, TextSelection selection) {
  if (!selection.isValid || selection.isCollapsed) return null;
  var start = selection.start.clamp(0, text.length);
  var end = selection.end.clamp(0, text.length);
  while (start < end && text[start].trim().isEmpty) {
    start++;
  }
  while (end > start && text[end - 1].trim().isEmpty) {
    end--;
  }
  return end > start ? (start, end) : null;
}

class PhraseSheet extends ConsumerStatefulWidget {
  const PhraseSheet({super.key, required this.verse, required this.style});

  final Verse verse;
  final TextStyle style;

  @override
  ConsumerState<PhraseSheet> createState() => _PhraseSheetState();
}

class _PhraseSheetState extends ConsumerState<PhraseSheet> {
  var _selection = const TextSelection.collapsed(offset: -1);

  Verse get _verse => widget.verse;
  VerseRef get _ref =>
      (book: _verse.book, chapter: _verse.chapter, verse: _verse.verse);

  Future<void> _apply(HighlightColor color) async {
    final range = trimmedRange(_verse.text, _selection);
    if (range == null) return;
    final (start, end) = range;
    try {
      await ref
          .read(userDataActionsProvider)
          .addPhrase(
            _ref,
            translation: _verse.translation,
            start: start,
            end: end,
            quote: _verse.text.substring(start, end),
            color: color,
          );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.saveFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final brightness = Theme.of(context).brightness;
    final phrases = [
      for (final p
          in ref.watch(phraseHighlightsProvider).valueOrNull ??
              <PhraseHighlight>[])
        if (p.ref == _ref && p.translation == _verse.translation) p,
    ];
    final segments = segmentVerse(
      _verse.text,
      phrases,
      translation: _verse.translation,
    );
    final canApply = trimmedRange(_verse.text, _selection) != null;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.highlightWords,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.highlightWordsHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            SelectableText.rich(
              TextSpan(
                children: [
                  for (final s in segments)
                    TextSpan(
                      text: s.text,
                      style: s.color == null
                          ? null
                          : TextStyle(
                              backgroundColor: highlightBackground(
                                s.color!,
                                brightness,
                              ),
                            ),
                    ),
                ],
              ),
              key: const Key('phrase-text'),
              style: widget.style,
              onSelectionChanged: (selection, _) =>
                  setState(() => _selection = selection),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                for (final c in HighlightColor.values)
                  Semantics(
                    button: true,
                    enabled: canApply,
                    label: highlightLabel(l10n, c),
                    excludeSemantics: true,
                    child: InkResponse(
                      key: Key('phrase-color-${c.name}'),
                      onTap: canApply ? () => _apply(c) : null,
                      radius: 32,
                      child: Opacity(
                        opacity: canApply ? 1 : 0.4,
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: highlightBackground(c, brightness),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Theme.of(context).colorScheme.outline,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                if (phrases.isNotEmpty)
                  TextButton(
                    key: const Key('phrase-clear'),
                    onPressed: () => ref
                        .read(userDataActionsProvider)
                        .clearPhrases(_ref, _verse.translation),
                    child: Text(l10n.removeWordHighlights),
                  ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.done),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
