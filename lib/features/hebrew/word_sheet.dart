import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../core/data/books.dart';
import '../../core/data/languages.dart';
import '../../core/models/hebrew_word.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/context_l10n.dart';
import 'morphology.dart';

typedef _VerseKey = ({int book, int chapter, int verse});

final _wordsProvider = FutureProvider.family<List<HebrewWord>, _VerseKey>((
  ref,
  key,
) async {
  final repo = await ref.watch(hebrewRepositoryProvider.future);
  return repo.words(book: key.book, chapter: key.chapter, verse: key.verse);
});

final _lexiconProvider = FutureProvider.family<LexiconEntry?, String>((
  ref,
  strongs,
) async {
  final repo = await ref.watch(hebrewRepositoryProvider.future);
  return repo.lexicon(strongs);
});

final _occurrencesProvider =
    FutureProvider.family<({int count, List<HebrewOccurrence> first}), String>((
      ref,
      strongs,
    ) async {
      final repo = await ref.watch(hebrewRepositoryProvider.future);
      return (
        count: await repo.countOccurrences(strongs),
        first: await repo.occurrences(strongs),
      );
    });

/// Shows the words of a Hebrew verse; tapping one shows its dictionary entry.
Future<void> showHebrewWordSheet(
  BuildContext context, {
  required int book,
  required int chapter,
  required int verse,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.75,
    maxChildSize: 0.95,
    builder: (context, controller) => HebrewWordSheet(
      book: book,
      chapter: chapter,
      verse: verse,
      controller: controller,
    ),
  ),
);

class HebrewWordSheet extends ConsumerStatefulWidget {
  const HebrewWordSheet({
    super.key,
    required this.book,
    required this.chapter,
    required this.verse,
    this.controller,
  });

  final int book;
  final int chapter;
  final int verse;
  final ScrollController? controller;

  @override
  ConsumerState<HebrewWordSheet> createState() => _HebrewWordSheetState();
}

class _HebrewWordSheetState extends ConsumerState<HebrewWordSheet> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final key = (
      book: widget.book,
      chapter: widget.chapter,
      verse: widget.verse,
    );
    final words = ref.watch(_wordsProvider(key));
    final title =
        '${bookName(widget.book, BibleLanguage.he)} ${widget.chapter}:${widget.verse}';
    return ListView(
      controller: widget.controller,
      padding: AppSpacing.screen,
      children: [
        Text(
          '${l10n.wordSheetTitle} · $title',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.md),
        ...words.when(
          loading: () => const [Center(child: CircularProgressIndicator())],
          error: (_, _) => [Text(l10n.wordLoadError)],
          data: (words) => words.isEmpty
              ? [Text(l10n.wordNoData)]
              : _content(context, words),
        ),
      ],
    );
  }

  List<Widget> _content(BuildContext context, List<HebrewWord> words) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final selected = words[_selected.clamp(0, words.length - 1)];
    return [
      Directionality(
        textDirection: TextDirection.rtl,
        child: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (var i = 0; i < words.length; i++)
              ChoiceChip(
                key: ValueKey('word-$i'),
                label: Text(
                  words[i].surface,
                  style: const TextStyle(
                    fontFamily: hebrewFontFamily,
                    fontSize: 22,
                    height: 1.8,
                  ),
                ),
                selected: i == _selected,
                onSelected: (_) => setState(() => _selected = i),
              ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.sm),
      Text(
        l10n.wordTapHint,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: scheme.onSurfaceVariant),
      ),
      const Divider(height: AppSpacing.xl),
      _WordDetail(word: selected, onOpen: _openVerse),
    ];
  }

  void _openVerse(HebrewOccurrence o) {
    Navigator.of(context).pop();
    context.go(AppRoutes.chapter(o.book, o.chapter, verse: o.verse));
  }
}

class _WordDetail extends ConsumerWidget {
  const _WordDetail({required this.word, required this.onOpen});

  final HebrewWord word;
  final void Function(HebrewOccurrence) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final strongs = word.strongs;
    final entry = strongs == null ? null : ref.watch(_lexiconProvider(strongs));
    final lexicon = entry?.valueOrNull;

    Widget labelled(String label, String value) => value.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(value, style: theme.textTheme.bodyLarge),
              ],
            ),
          );

    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            word.surface,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              fontFamily: hebrewFontFamily,
              fontSize: 40,
              height: 1.8,
            ),
          ),
          if (lexicon != null && lexicon.transliteration.isNotEmpty)
            Text(
              [
                lexicon.transliteration,
                if (lexicon.pronunciation.isNotEmpty)
                  '(${lexicon.pronunciation})',
              ].join(' '),
              style: theme.textTheme.titleMedium,
            ),
          const SizedBox(height: AppSpacing.md),
          if (strongs != null)
            labelled(l10n.strongsNumber(strongs), lexicon?.lemma ?? ''),
          labelled(l10n.wordMeaning, lexicon?.definition ?? ''),
          labelled(l10n.wordGrammar, describeMorph(word.morph).join(' + ')),
          labelled(l10n.wordOrigin, lexicon?.derivation ?? ''),
          labelled(l10n.wordKjv, lexicon?.kjv ?? ''),
          if (strongs != null) _Occurrences(strongs: strongs, onOpen: onOpen),
          if (strongs != null)
            TextButton.icon(
              key: const Key('open-lexicon'),
              icon: const Icon(Icons.menu_book_outlined),
              label: Text(l10n.wordAllOccurrences),
              onPressed: () {
                Navigator.of(context).pop();
                context.push(AppRoutes.strongs(strongs));
              },
            ),
        ],
      ),
    );
  }
}

class _Occurrences extends ConsumerWidget {
  const _Occurrences({required this.strongs, required this.onOpen});

  final String strongs;
  final void Function(HebrewOccurrence) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final data = ref.watch(_occurrencesProvider(strongs)).valueOrNull;
    if (data == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.wordOccurrences(data.count),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        if (data.count > data.first.length)
          Text(
            l10n.wordOccurrencesShown(data.first.length),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final o in data.first)
              ActionChip(
                label: Text(
                  '${bookName(o.book, BibleLanguage.he)} ${o.chapter}:${o.verse}',
                ),
                onPressed: () => onOpen(o),
              ),
          ],
        ),
      ],
    );
  }
}
