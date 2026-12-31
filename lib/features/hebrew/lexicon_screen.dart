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

final lexiconEntryProvider = FutureProvider.family<LexiconEntry?, String>((
  ref,
  strongs,
) async {
  final repo = await ref.watch(hebrewRepositoryProvider.future);
  return repo.lexicon(strongs);
});

/// Every verse where a Strong's number occurs.
final allOccurrencesProvider =
    FutureProvider.family<({int count, List<HebrewOccurrence> verses}), String>(
      (ref, strongs) async {
        final repo = await ref.watch(hebrewRepositoryProvider.future);
        return (
          count: await repo.countOccurrences(strongs),
          verses: await repo.occurrences(strongs, limit: 5000),
        );
      },
    );

/// The text of one Hebrew verse, loaded as the list shows it.
final _hebrewVerseProvider = FutureProvider.family<String?, HebrewOccurrence>((
  ref,
  o,
) async {
  final repo = await ref.watch(bibleRepositoryProvider.future);
  final verse = await repo.verse(
    translation: 'WLC',
    book: o.book,
    chapter: o.chapter,
    verse: o.verse,
  );
  return verse?.text;
});

/// The dictionary entry of a Strong's number and every verse it occurs in.
class LexiconScreen extends ConsumerWidget {
  const LexiconScreen({super.key, required this.number});

  /// For example `H430`.
  final String number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final entry = ref.watch(lexiconEntryProvider(number));
    final occurrences = ref.watch(allOccurrencesProvider(number));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.strongsNumber(number))),
      body: entry.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.wordLoadError)),
        data: (e) => e == null
            ? Center(child: Text(l10n.strongsNotFound(number)))
            : _body(context, e, occurrences),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    LexiconEntry e,
    AsyncValue<({int count, List<HebrewOccurrence> verses})> occurrences,
  ) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final verses = occurrences.valueOrNull?.verses ?? const [];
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

    return ListView.builder(
      padding: AppSpacing.screen,
      // The entry first, then one row for each verse, built as you scroll
      // (H430 is in more than two thousand).
      itemCount: verses.length + 2,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                e.lemma,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontFamily: hebrewFontFamily,
                  fontSize: 40,
                  height: 1.8,
                ),
              ),
              Text(
                [
                  e.transliteration,
                  if (e.pronunciation.isNotEmpty) '(${e.pronunciation})',
                ].join(' '),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              labelled(l10n.wordMeaning, e.definition),
              labelled(l10n.wordOrigin, e.derivation),
              labelled(l10n.wordKjv, e.kjv),
              const Divider(),
            ],
          );
        }
        if (i == 1) {
          final count = occurrences.valueOrNull?.count;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Semantics(
              header: true,
              child: Text(
                count == null
                    ? ''
                    : count == 0
                    ? l10n.wordNeverUsed
                    : l10n.wordOccurrences(count),
                style: theme.textTheme.titleSmall,
              ),
            ),
          );
        }
        return _OccurrenceTile(verses[i - 2]);
      },
    );
  }
}

class _OccurrenceTile extends ConsumerWidget {
  const _OccurrenceTile(this.o);

  final HebrewOccurrence o;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = ref.watch(_hebrewVerseProvider(o)).valueOrNull;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        '${bookName(o.book, BibleLanguage.he)} ${o.chapter}:${o.verse}',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: text == null
          ? null
          : Text(
              text,
              textDirection: TextDirection.rtl,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: hebrewFontFamily, height: 1.8),
            ),
      onTap: () =>
          context.go(AppRoutes.chapter(o.book, o.chapter, verse: o.verse)),
    );
  }
}
