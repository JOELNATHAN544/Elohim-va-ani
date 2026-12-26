import 'dart:async';

import '../../core/widgets/translation_menu.dart';
import '../../core/data/languages.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../core/data/books.dart';
import '../../core/data/hebrew_text.dart';
import '../../core/models/hebrew_word.dart';
import '../../core/data/search.dart';
import '../../core/providers.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/context_l10n.dart';

/// The most results shown. A common word can match thousands of verses.
const searchResultLimit = 200;

typedef SearchRequest = ({String query, String translation, SearchScope scope});

final searchResultsProvider = FutureProvider.autoDispose
    .family<List<SearchHit>, SearchRequest>((ref, r) async {
      final repo = await ref.watch(bibleRepositoryProvider.future);
      return repo.search(
        query: r.query,
        translation: r.translation,
        scope: r.scope,
        limit: searchResultLimit,
      );
    });

/// Full-text search across a translation, plus jumping to a typed reference.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';
  SearchScope _scope = SearchScope.all;
  String? _translation;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    _debounce?.cancel();
    setState(() {}); // shows or hides the clear button
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _query = text.trim());
    });
  }

  void _clear() {
    _debounce?.cancel();
    _controller.clear();
    setState(() => _query = '');
  }

  void _open(int book, int chapter, [int? verse]) =>
      context.go(AppRoutes.chapter(book, chapter, verse: verse));

  Future<void> _pickBook(BibleLanguage language) async {
    final id = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        builder: (context, controller) => ListView(
          controller: controller,
          children: [
            for (final b in bibleBooks)
              ListTile(
                title: Text(bookName(b.id, language)),
                onTap: () => Navigator.of(context).pop(b.id),
              ),
          ],
        ),
      ),
    );
    if (id != null && mounted) setState(() => _scope = SearchScope.book(id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = ref.watch(settingsProvider);
    // Search is for the texts in Latin letters; Hebrew has its own matching.
    final translation =
        _translation ??
        translationOrFallback(settings.translation, defaultTranslation);
    final translations = [
      for (final t
          in ref.watch(translationsProvider).valueOrNull ?? [translation])
        if (!hebrewTranslations.contains(t)) t,
    ];
    final isBook =
        _scope != SearchScope.all &&
        _scope != SearchScope.oldTestament &&
        _scope != SearchScope.newTestament;

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l10n.searchHint,
            border: InputBorder.none,
          ),
          onChanged: _onChanged,
          onSubmitted: (t) {
            _debounce?.cancel();
            setState(() => _query = t.trim());
          },
        ),
        actions: [
          if (_controller.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: l10n.searchClear,
              onPressed: _clear,
            ),
          PopupMenuButton<String>(
            tooltip: l10n.searchTranslation,
            initialValue: translation,
            onSelected: (code) => setState(() => _translation = code),
            itemBuilder: (_) => translationMenuItems(context, translations),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Center(child: Text(translation)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                for (final (label, scope) in [
                  (l10n.scopeAll, SearchScope.all),
                  (l10n.scopeOld, SearchScope.oldTestament),
                  (l10n.scopeNew, SearchScope.newTestament),
                ]) ...[
                  ChoiceChip(
                    label: Text(label),
                    selected: _scope == scope,
                    onSelected: (_) => setState(() => _scope = scope),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                ChoiceChip(
                  label: Text(
                    isBook
                        ? bookName(_scope.firstBook, languageOf(translation))
                        : l10n.scopeBook,
                  ),
                  avatar: const Icon(Icons.arrow_drop_down),
                  selected: isBook,
                  onSelected: (_) => _pickBook(languageOf(translation)),
                ),
              ],
            ),
          ),
          Expanded(child: _results(context, translation)),
        ],
      ),
    );
  }

  Widget _results(BuildContext context, String translation) {
    final l10n = context.l10n;
    if (_query.isEmpty) {
      return _Message(
        icon: Icons.search,
        title: l10n.searchStart,
        hint: l10n.searchStartHint,
      );
    }
    // A Strong's number (H430) or a Hebrew word looks in the Hebrew dictionary.
    if (strongsNumberIn(_query) != null || hasHebrewLetter(_query)) {
      return _HebrewEntries(query: _query);
    }
    final typed = parseReference(_query);
    final goTo = typed == null
        ? null
        : ListTile(
            leading: const Icon(Icons.arrow_forward),
            title: Text(
              l10n.searchGoTo(typed.toString()),
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            onTap: () => _open(typed.book, typed.chapter, typed.verse),
          );

    final results = typed == null
        ? _watchResults(translation)
        : const AsyncValue<List<SearchHit>>.data([]);
    return results.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => _Message(
        icon: Icons.error_outline,
        title: l10n.searchError,
        action: FilledButton(
          onPressed: () => ref.invalidate(searchResultsProvider),
          child: Text(l10n.tryAgain),
        ),
      ),
      data: (hits) {
        final words = searchWords(_query);
        if (hits.isEmpty && goTo == null) {
          return _Message(
            icon: Icons.search_off,
            title: l10n.searchNoResults(_query),
          );
        }
        // Built as you scroll: up to 200 results, each with highlighting.
        final header = (goTo != null ? 1 : 0) + (hits.isNotEmpty ? 1 : 0);
        return ListView.builder(
          itemCount: header + hits.length,
          itemBuilder: (context, i) {
            if (goTo != null && i == 0) return goTo;
            if (hits.isNotEmpty && i == header - 1) {
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Text(
                  hits.length >= searchResultLimit
                      ? l10n.searchLimitReached(hits.length)
                      : l10n.searchResultCount(hits.length),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              );
            }
            final h = hits[i - header];
            return ListTile(
              title: Text(
                h.reference,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: _Snippet(text: h.text, words: words),
              onTap: () => _open(h.book, h.chapter, h.verse),
            );
          },
        );
      },
    );
  }

  AsyncValue<List<SearchHit>> _watchResults(String translation) => ref.watch(
    searchResultsProvider((
      query: _query,
      translation: translation,
      scope: _scope,
    )),
  );
}

final _hebrewEntriesProvider =
    FutureProvider.family<List<LexiconEntry>, String>((ref, query) async {
      final repo = await ref.watch(hebrewRepositoryProvider.future);
      final number = strongsNumberIn(query);
      if (number != null) {
        final entry = await repo.lexicon(number);
        return [?entry];
      }
      return repo.findWord(query);
    });

/// Dictionary entries for a typed Strong's number or Hebrew word.
class _HebrewEntries extends ConsumerWidget {
  const _HebrewEntries({required this.query});

  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return ref
        .watch(_hebrewEntriesProvider(query))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => _Message(
            icon: Icons.error_outline,
            title: l10n.searchError,
            action: FilledButton(
              onPressed: () => ref.invalidate(_hebrewEntriesProvider(query)),
              child: Text(l10n.tryAgain),
            ),
          ),
          data: (entries) => entries.isEmpty
              ? _Message(
                  icon: Icons.search_off,
                  title: l10n.searchNoResults(query),
                )
              : ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      child: Text(
                        l10n.searchHebrewEntries,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    for (final e in entries)
                      ListTile(
                        key: ValueKey('entry-${e.strongs}'),
                        leading: Text(
                          e.strongs,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        title: Text(
                          e.lemma,
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.start,
                          style: const TextStyle(
                            fontFamily: hebrewFontFamily,
                            fontSize: 20,
                          ),
                        ),
                        subtitle: Text(
                          [
                            e.transliteration,
                            if (e.definition.isNotEmpty) e.definition,
                          ].join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => context.push(AppRoutes.strongs(e.strongs)),
                      ),
                  ],
                ),
        );
  }
}

/// The verse text with the matched words in bold on a tinted background.
class _Snippet extends StatelessWidget {
  const _Snippet({required this.text, required this.words});

  final String text;
  final List<String> words;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spans = <TextSpan>[];
    var at = 0;
    for (final (start, end) in matchRanges(text, words)) {
      if (start > at) spans.add(TextSpan(text: text.substring(at, start)));
      spans.add(
        TextSpan(
          text: text.substring(start, end),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            backgroundColor: scheme.tertiaryContainer,
            color: scheme.onTertiaryContainer,
          ),
        ),
      );
      at = end;
    }
    if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
    return Text.rich(
      TextSpan(children: spans),
      maxLines: 4,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    this.hint,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? hint;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    // Scrolls, so large text sizes never overflow.
    return Center(
      child: SingleChildScrollView(
        padding: AppSpacing.screen,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: AppSpacing.sm),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (hint != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(hint!, textAlign: TextAlign.center),
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpacing.md),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
