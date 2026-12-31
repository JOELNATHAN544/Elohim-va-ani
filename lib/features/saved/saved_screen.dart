import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../core/data/books.dart';
import '../../core/data/languages.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/highlight_colors.dart';
import '../../core/user_data/providers.dart';
import '../../core/user_data/user_data.dart';
import '../../core/user_data/verse_text.dart';
import '../../core/widgets/async_value_view.dart';
import '../../l10n/context_l10n.dart';
import '../reader/note_editor.dart';

enum BookmarkSort { bibleOrder, dateAdded }

/// Bookmarks, highlights and notes in one place.
class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.navSaved),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.savedBookmarks),
              Tab(text: l10n.savedHighlights),
              Tab(text: l10n.savedNotes),
            ],
          ),
        ),
        body: const TabBarView(
          children: [_BookmarksTab(), _HighlightsTab(), _NotesTab()],
        ),
      ),
    );
  }
}

String _reference(BibleLanguage language, int book, int chapter, int verse) =>
    '${bookName(book, language)} $chapter:$verse';

/// Deletes an item and offers Undo.
void _deleteWithUndo(
  BuildContext context,
  WidgetRef ref,
  UserItemKind kind,
  String id,
) {
  final actions = ref.read(userDataActionsProvider);
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  actions.delete(kind, id);
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(l10n.itemDeleted),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: l10n.undo,
          onPressed: () => actions.restore(kind, id),
        ),
      ),
    );
}

class _Empty extends StatelessWidget {
  const _Empty(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: AppSpacing.screen,
      child: Text(message, textAlign: TextAlign.center),
    ),
  );
}

/// One saved item: swipe it away or use the delete button; tap to open.
class _Row extends ConsumerWidget {
  const _Row({
    required this.id,
    required this.kind,
    required this.ref,
    required this.onTap,
    this.leading,
    this.extra,
    this.showVerse = true,
  });

  final String id;
  final UserItemKind kind;
  final VerseRef ref;
  final VoidCallback onTap;
  final Widget? leading;
  final String? extra;

  /// False for a highlighted phrase, which shows its own words instead.
  final bool showVerse;

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) {
    final reference = _reference(
      widgetRef.watch(languageProvider),
      ref.book,
      ref.chapter,
      ref.verse,
    );
    final verse = widgetRef.watch(verseTextProvider(ref)).valueOrNull;
    return Dismissible(
      key: ValueKey('${kind.name}-$id'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Theme.of(context).colorScheme.errorContainer,
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: AppSpacing.md),
        child: const Icon(Icons.delete_outline),
      ),
      onDismissed: (_) => _deleteWithUndo(context, widgetRef, kind, id),
      child: ListTile(
        leading: leading,
        title: Text(reference),
        subtitle: Text(
          [?extra, if (showVerse) ?verse?.text].join('\n'),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        isThreeLine: extra != null && showVerse,
        onTap: onTap,
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: context.l10n.deleteItem(reference),
          onPressed: () => _deleteWithUndo(context, widgetRef, kind, id),
        ),
      ),
    );
  }
}

void _open(BuildContext context, VerseRef r) =>
    context.go(AppRoutes.chapter(r.book, r.chapter, verse: r.verse));

class _BookmarksTab extends ConsumerStatefulWidget {
  const _BookmarksTab();

  @override
  ConsumerState<_BookmarksTab> createState() => _BookmarksTabState();
}

class _BookmarksTabState extends ConsumerState<_BookmarksTab> {
  var _sort = BookmarkSort.bibleOrder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AsyncValueView<List<Bookmark>>(
      value: ref.watch(bookmarksProvider),
      errorMessage: l10n.errorGeneric,
      onRetry: () => ref.invalidate(bookmarksProvider),
      data: (items) {
        if (items.isEmpty) return _Empty(l10n.emptyBookmarks);
        final sorted = [...items];
        if (_sort == BookmarkSort.dateAdded) {
          sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        }
        return Column(
          children: [
            Padding(
              padding: AppSpacing.screen,
              child: SegmentedButton<BookmarkSort>(
                segments: [
                  ButtonSegment(
                    value: BookmarkSort.bibleOrder,
                    label: Text(l10n.sortBibleOrder),
                  ),
                  ButtonSegment(
                    value: BookmarkSort.dateAdded,
                    label: Text(l10n.sortDateAdded),
                  ),
                ],
                selected: {_sort},
                onSelectionChanged: (s) => setState(() => _sort = s.first),
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final b in sorted)
                    _Row(
                      id: b.id,
                      kind: UserItemKind.bookmark,
                      ref: b.ref,
                      onTap: () => _open(context, b.ref),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HighlightsTab extends ConsumerWidget {
  const _HighlightsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final brightness = Theme.of(context).brightness;
    final phrases =
        ref.watch(phraseHighlightsProvider).valueOrNull ?? <PhraseHighlight>[];
    return AsyncValueView<List<Highlight>>(
      value: ref.watch(highlightsProvider),
      errorMessage: l10n.errorGeneric,
      onRetry: () => ref.invalidate(highlightsProvider),
      data: (items) {
        if (items.isEmpty && phrases.isEmpty) {
          return _Empty(l10n.emptyHighlights);
        }
        return ListView(
          children: [
            for (final p in phrases)
              _Row(
                id: p.id,
                kind: UserItemKind.phrase,
                ref: p.ref,
                extra: '“${p.quote}”',
                showVerse: false,
                leading: CircleAvatar(
                  radius: 12,
                  backgroundColor: highlightBackground(p.color, brightness),
                ),
                onTap: () => _open(context, p.ref),
              ),
            for (final h in items)
              _Row(
                id: h.id,
                kind: UserItemKind.highlight,
                ref: h.ref,
                leading: CircleAvatar(
                  radius: 12,
                  backgroundColor: highlightBackground(h.color, brightness),
                ),
                onTap: () => _open(context, h.ref),
              ),
          ],
        );
      },
    );
  }
}

class _NotesTab extends ConsumerStatefulWidget {
  const _NotesTab();

  @override
  ConsumerState<_NotesTab> createState() => _NotesTabState();
}

class _NotesTabState extends ConsumerState<_NotesTab> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AsyncValueView<List<Note>>(
      value: ref.watch(notesProvider),
      errorMessage: l10n.errorGeneric,
      onRetry: () => ref.invalidate(notesProvider),
      data: (all) {
        if (all.isEmpty) return _Empty(l10n.emptyNotes);
        final q = _query.trim().toLowerCase();
        final items = q.isEmpty
            ? all
            : [
                for (final n in all)
                  if (n.body.toLowerCase().contains(q) ||
                      _reference(
                        ref.read(languageProvider),
                        n.book,
                        n.chapter,
                        n.verse,
                      ).toLowerCase().contains(q))
                    n,
              ];
        return Column(
          children: [
            Padding(
              padding: AppSpacing.screen,
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l10n.searchNotes,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? _Empty(l10n.noNotesMatch)
                  : ListView(
                      children: [
                        for (final n in items)
                          _Row(
                            id: n.id,
                            kind: UserItemKind.note,
                            ref: n.ref,
                            extra: n.body,
                            onTap: () => showNoteEditor(context, n.ref),
                          ),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}
