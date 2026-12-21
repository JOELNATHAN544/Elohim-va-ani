import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../core/data/books.dart';
import '../../core/models/verse.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/async_value_view.dart';

/// Verses of one chapter in the default translation.
final chapterProvider =
    FutureProvider.family<List<Verse>, ({int book, int chapter})>((
      ref,
      loc,
    ) async {
      final repo = await ref.watch(bibleRepositoryProvider.future);
      return repo.chapter(
        translation: defaultTranslation,
        book: loc.book,
        chapter: loc.chapter,
      );
    });

/// Reads one chapter. The position comes from the route, so deep links,
/// notifications and the back button all work the same way.
class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({
    super.key,
    required this.book,
    required this.chapter,
    this.verse,
  });

  final int book;
  final int chapter;

  /// Verse to highlight and scroll into view, if any.
  final int? verse;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  final _targetKey = GlobalKey();
  bool _scrolled = false;

  @override
  void didUpdateWidget(ReaderScreen old) {
    super.didUpdateWidget(old);
    // The same chapter can be opened again on another verse (a new deep link
    // keeps this State), so the one-time scroll must run again.
    if (old.verse != widget.verse) _scrolled = false;
  }

  void _scrollToTarget() {
    if (_scrolled || widget.verse == null) return;
    final ctx = _targetKey.currentContext;
    if (ctx == null) return;
    _scrolled = true;
    Scrollable.ensureVisible(ctx, alignment: 0.2);
  }

  @override
  Widget build(BuildContext context) {
    final loc = (book: widget.book, chapter: widget.chapter);
    final verses = ref.watch(chapterProvider(loc));
    final book = bookById(widget.book);
    final styles = AppTextStyles.of(context);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Flexible(
              child: DropdownButton<int>(
                value: widget.book,
                isExpanded: true,
                underline: const SizedBox.shrink(),
                items: [
                  for (final b in bibleBooks)
                    DropdownMenuItem(value: b.id, child: Text(b.name)),
                ],
                onChanged: (id) =>
                    id == null ? null : context.go(AppRoutes.chapter(id, 1)),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            DropdownButton<int>(
              value: widget.chapter,
              underline: const SizedBox.shrink(),
              items: [
                for (var c = 1; c <= book.chapters; c++)
                  DropdownMenuItem(value: c, child: Text('$c')),
              ],
              onChanged: (c) => c == null
                  ? null
                  : context.go(AppRoutes.chapter(widget.book, c)),
            ),
          ],
        ),
      ),
      body: AsyncValueView<List<Verse>>(
        value: verses,
        errorMessage: 'Could not load this chapter.',
        onRetry: () {
          ref.invalidate(bibleRepositoryProvider);
          ref.invalidate(chapterProvider(loc));
        },
        data: (verses) {
          if (verses.isEmpty) {
            return const Center(
              child: Text('No text found. Build the Bible database first.'),
            );
          }
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _scrollToTarget(),
          );
          // A chapter has at most 176 short verses, so building them all keeps
          // scrolling to a deep-linked verse reliable (a lazy list would not
          // have built the target yet).
          return SingleChildScrollView(
            padding: AppSpacing.screen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final v in verses)
                  Container(
                    key: v.verse == widget.verse ? _targetKey : null,
                    margin: const EdgeInsetsDirectional.only(
                      bottom: AppSpacing.sm,
                    ),
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: v.verse == widget.verse
                          ? scheme.secondaryContainer
                          : null,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${v.verse} ',
                            style: styles.verseNumber,
                          ),
                          TextSpan(text: v.text),
                        ],
                      ),
                      style: styles.verse,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
