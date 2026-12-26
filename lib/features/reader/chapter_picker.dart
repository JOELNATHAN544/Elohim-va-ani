import 'package:material_ui/material_ui.dart';

import '../../core/data/books.dart';
import '../../core/data/chapter_navigation.dart';
import '../../core/data/languages.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/context_l10n.dart';

/// Lets the user choose any book, then any chapter of it. Returns the chosen
/// chapter, or null if dismissed.
Future<ChapterRef?> showChapterPicker(
  BuildContext context, {
  int? currentBook,
  BibleLanguage language = BibleLanguage.en,
}) {
  return showModalBottomSheet<ChapterRef>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) =>
        ChapterPickerSheet(initialBook: currentBook, language: language),
  );
}

class ChapterPickerSheet extends StatefulWidget {
  const ChapterPickerSheet({
    super.key,
    this.initialBook,
    this.language = BibleLanguage.en,
  });

  /// Language the book names are shown in.
  final BibleLanguage language;

  /// Book whose chapters are shown first, if any.
  final int? initialBook;

  @override
  State<ChapterPickerSheet> createState() => _ChapterPickerSheetState();
}

class _ChapterPickerSheetState extends State<ChapterPickerSheet> {
  int? _book;

  @override
  void initState() {
    super.initState();
    _book = widget.initialBook;
  }

  @override
  Widget build(BuildContext context) {
    final book = _book;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, controller) => book == null
          ? _BookList(
              controller: controller,
              language: widget.language,
              onPick: (id) => setState(() => _book = id),
            )
          : _ChapterGrid(
              controller: controller,
              book: bookById(book),
              language: widget.language,
              onBack: () => setState(() => _book = null),
              onPick: (chapter) =>
                  Navigator.of(context).pop((book: book, chapter: chapter)),
            ),
    );
  }
}

class _BookList extends StatelessWidget {
  const _BookList({
    required this.controller,
    required this.onPick,
    required this.language,
  });

  final BibleLanguage language;

  final ScrollController controller;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final headerStyle = Theme.of(context).textTheme.titleSmall
        ?.copyWith(color: Theme.of(context).colorScheme.primary);
    return ListView(
      controller: controller,
      children: [
        // The Hebrew text has the Old Testament only.
        for (final b
            in language == BibleLanguage.he
                ? bibleBooks.take(oldTestamentBookCount)
                : bibleBooks) ...[
          if (b.id == 1 || b.id == oldTestamentBookCount + 1)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: Text(
                b.id == 1
                    ? context.l10n.oldTestament
                    : context.l10n.newTestament,
                style: headerStyle,
              ),
            ),
          ListTile(
            title: Text(bookName(b.id, language)),
            trailing: Text('${chaptersIn(b.id, language)}'),
            onTap: () => onPick(b.id),
          ),
        ],
      ],
    );
  }
}

class _ChapterGrid extends StatelessWidget {
  const _ChapterGrid({
    required this.controller,
    required this.book,
    required this.language,
    required this.onBack,
    required this.onPick,
  });

  final ScrollController controller;
  final BibleBook book;
  final BibleLanguage language;
  final VoidCallback onBack;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: context.l10n.allBooks,
            onPressed: onBack,
          ),
          title: Text(bookName(book.id, language)),
          subtitle: Text(
            context.l10n.chaptersCount(chaptersIn(book.id, language)),
          ),
        ),
        Expanded(
          child: GridView.builder(
            controller: controller,
            padding: AppSpacing.screen,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 64,
              mainAxisSpacing: AppSpacing.sm,
              crossAxisSpacing: AppSpacing.sm,
            ),
            itemCount: chaptersIn(book.id, language),
            itemBuilder: (context, i) => FilledButton.tonal(
              style: FilledButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, 48),
              ),
              onPressed: () => onPick(i + 1),
              child: Semantics(
                label: context.l10n.chapterNumber(i + 1),
                excludeSemantics: true,
                child: Text('${i + 1}'),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
