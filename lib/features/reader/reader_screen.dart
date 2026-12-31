import 'dart:async';

import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../core/data/books.dart';
import '../../core/widgets/translation_menu.dart';
import '../../core/data/chapter_navigation.dart';
import '../../core/models/verse.dart';
import '../../core/providers.dart';
import '../../core/settings/reading_position.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/highlight_colors.dart';
import '../../core/user_data/providers.dart';
import '../../core/user_data/user_data.dart';
import '../../l10n/context_l10n.dart';
import '../../core/widgets/async_value_view.dart';
import 'chapter_picker.dart';
import '../share/share_sheet.dart';
import 'note_editor.dart';
import 'phrase_sheet.dart';
import '../../core/user_data/phrase_anchor.dart';
import '../../core/data/languages.dart';
import '../../core/data/verse_map.dart';
import 'verse_actions.dart';
import '../hebrew/word_sheet.dart';

/// Verses of one chapter in the selected translation.
final chapterProvider =
    FutureProvider.family<List<Verse>, ({int book, int chapter})>((
      ref,
      loc,
    ) async {
      final repo = await ref.watch(bibleRepositoryProvider.future);
      final translation = ref.watch(
        settingsProvider.select((s) => s.translation),
      );
      return repo.chapter(
        translation: translation,
        book: loc.book,
        chapter: loc.chapter,
      );
    });

/// The translation read next to the Hebrew, by Hebrew verse number: the
/// English verses the verse map says match each Hebrew verse. Null when
/// Hebrew is not selected or no translation is paired with it.
final pairedVersesProvider =
    FutureProvider.family<Map<int, List<Verse>>?, ({int book, int chapter})>((
      ref,
      loc,
    ) async {
      final settings = ref.watch(settingsProvider);
      final paired = settings.pairedTranslation;
      if (paired == null ||
          languageOf(settings.translation) != BibleLanguage.he) {
        return null;
      }
      final repo = await ref.watch(bibleRepositoryProvider.future);
      final map = await ref.watch(verseMapProvider.future);
      final hebrew = await ref.watch(chapterProvider(loc).future);
      final chapters = map.englishChapters(
        loc.book,
        loc.chapter,
        hebrew.map((v) => v.verse),
      );
      final english = <VerseAddress, Verse>{};
      for (final c in chapters) {
        for (final v in await repo.chapter(
          translation: paired,
          book: loc.book,
          chapter: c,
        )) {
          english[(chapter: v.chapter, verse: v.verse)] = v;
        }
      }
      return {
        for (final h in hebrew)
          h.verse: [
            for (final a in map.englishFor(loc.book, loc.chapter, h.verse))
              if (english[a] != null) english[a]!,
          ],
      };
    });

/// Reads one chapter. The position comes from the route, so deep links,
/// notifications and the back button all work the same way.
class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({
    super.key,
    required this.book,
    required this.chapter,
    this.verse,
    this.resume = false,
  });

  final int book;
  final int chapter;

  /// Verse to highlight and scroll into view, if any.
  final int? verse;

  /// Scroll to where the user stopped the last time they read this chapter.
  final bool resume;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  final _scroll = ScrollController();
  final _targetKey = GlobalKey();
  Timer? _saveTimer;
  bool _positioned = false;
  int? _selected;
  double? _resumeFraction;

  @override
  void initState() {
    super.initState();
    final saved = ref.read(readingPositionProvider);
    if (widget.resume &&
        widget.verse == null &&
        saved != null &&
        saved.book == widget.book &&
        saved.chapter == widget.chapter) {
      _resumeFraction = saved.scrollFraction;
    }
    // Remember the chapter as soon as it is opened.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(readingPositionProvider.notifier)
          .save(widget.book, widget.chapter, _resumeFraction ?? 0);
    });
  }

  @override
  void didUpdateWidget(ReaderScreen old) {
    super.didUpdateWidget(old);
    // The same chapter can be opened again on another verse (a new deep link
    // keeps this State), so the one-time positioning must run again.
    if (old.verse != widget.verse) _positioned = false;
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  /// Scroll to the deep-linked verse, or restore the saved position, once.
  void _positionOnce() {
    if (_positioned) return;
    final ctx = _targetKey.currentContext;
    if (widget.verse != null && ctx != null) {
      _positioned = true;
      Scrollable.ensureVisible(ctx, alignment: 0.2);
    } else if (_resumeFraction != null && _scroll.hasClients) {
      _positioned = true;
      _scroll.jumpTo(_resumeFraction! * _scroll.position.maxScrollExtent);
    }
  }

  /// Saves the scroll position shortly after scrolling stops.
  bool _onScrollEnd(ScrollEndNotification n) {
    _saveTimer?.cancel();
    final max = n.metrics.maxScrollExtent;
    final fraction = max <= 0 ? 0.0 : (n.metrics.pixels / max).clamp(0.0, 1.0);
    _saveTimer = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      ref
          .read(readingPositionProvider.notifier)
          .save(widget.book, widget.chapter, fraction);
    });
    return false;
  }

  void _go(ChapterRef? target) {
    if (target == null) return;
    context.go(AppRoutes.chapter(target.book, target.chapter));
  }

  Future<void> _pick() async {
    final target = await showChapterPicker(
      context,
      language: ref.read(languageProvider),
    );
    if (!mounted) return;
    _go(target);
  }

  void _onSwipe(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (v.abs() < 300) return;
    // Swiping towards the start of the line goes forward in the text.
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final towardsNext = rtl ? v > 0 : v < 0;
    _go(
      towardsNext
          ? nextChapter(widget.book, widget.chapter, ref.read(languageProvider))
          : previousChapter(
              widget.book,
              widget.chapter,
              ref.read(languageProvider),
            ),
    );
  }

  Future<void> _copy(Verse v) async {
    await Clipboard.setData(ClipboardData(text: v.shareText));
    if (!mounted) return;
    setState(() => _selected = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.copied),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Verse widgets by verse number, with what they were built from. A verse
  /// whose inputs did not change gets the very same widget back, so Flutter
  /// skips it instead of rebuilding and laying out all of the chapter.
  final _tiles = <int, (Object, _VerseTile)>{};

  Widget _tileFor(
    Verse v, {
    required bool selected,
    required bool target,
    required HighlightColor? highlight,
    required bool bookmarked,
    required bool hasNote,
    required List<PhraseHighlight> phrases,
    required double scale,
    required TextStyle verseStyle,
    required TextStyle numberStyle,
    List<Verse>? paired,
  }) {
    final pairedText = paired == null || paired.isEmpty
        ? null
        : paired.map((p) => p.text).join(' ');
    final inputs = (
      v.verse,
      v.text,
      selected,
      target,
      highlight,
      bookmarked,
      hasNote,
      phraseKey(phrases),
      v.translation,
      scale,
      verseStyle,
      numberStyle,
      pairedText,
    );
    final cached = _tiles[v.verse];
    if (cached != null && cached.$1 == inputs) return cached.$2;
    final tile = _VerseTile(
      key: ValueKey(v.verse),
      number: v.verse,
      text: v.text,
      selected: selected,
      target: target,
      targetKey: _targetKey,
      highlight: highlight,
      bookmarked: bookmarked,
      hasNote: hasNote,
      segments: phrases.isEmpty
          ? null
          : segmentVerse(v.text, phrases, translation: v.translation),
      rightToLeft: languageOf(v.translation).rightToLeft,
      scale: scale,
      verseStyle: verseStyle,
      numberStyle: numberStyle,
      pairedText: pairedText,
      onTap: _toggleSelected,
    );
    _tiles[v.verse] = (inputs, tile);
    return tile;
  }

  void _toggleSelected(int verse) =>
      setState(() => _selected = _selected == verse ? null : verse);

  VerseRef _ref(int verse) =>
      (book: widget.book, chapter: widget.chapter, verse: verse);

  /// Runs a change to the saved data, telling the user if it fails.
  Future<void> _save(Future<void> Function() change) async {
    try {
      await change();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.saveFailed)));
    }
  }

  void _share(Verse v) => showShareSheet(
    context,
    ShareContent(
      text: v.text,
      reference: '${v.reference} (${v.translation})',
      shareText: v.shareText,
    ),
  );

  Future<void> _pickHighlight(int verse, Highlight? current) async {
    final result = await showHighlightPicker(context, current: current?.color);
    if (result == null || !mounted) return;
    final actions = ref.read(userDataActionsProvider);
    await _save(
      () => actions.setHighlight(
        _ref(verse),
        result.remove || result.color == current?.color ? null : result.color,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = (book: widget.book, chapter: widget.chapter);
    final marks = ref.watch(chapterMarksProvider(loc));
    final verses = ref.watch(chapterProvider(loc));
    final paired = ref.watch(pairedVersesProvider(loc)).valueOrNull;
    final settings = ref.watch(settingsProvider);
    final translations = ref.watch(translationsProvider).valueOrNull;
    final language = ref.watch(languageProvider);
    final bookTitle = bookName(widget.book, language);
    final prev = previousChapter(widget.book, widget.chapter, language);
    final next = nextChapter(widget.book, widget.chapter, language);

    return Scaffold(
      appBar: AppBar(
        title: TextButton(
          onPressed: _pick,
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            textStyle: Theme.of(context).textTheme.titleLarge,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  '$bookTitle ${widget.chapter}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.arrow_drop_down),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: context.l10n.search,
            onPressed: () => context.push(AppRoutes.search),
          ),
          if (languageOf(settings.translation) == BibleLanguage.he)
            PopupMenuButton<String>(
              tooltip: context.l10n.pairedTranslation,
              icon: const Icon(Icons.vertical_split),
              initialValue: settings.pairedTranslation ?? '',
              onSelected: (code) => ref
                  .read(settingsProvider.notifier)
                  .setPairedTranslation(code.isEmpty ? null : code),
              itemBuilder: (_) => [
                PopupMenuItem(value: '', child: Text(context.l10n.pairedNone)),
                for (final t in translations ?? const <String>[])
                  if (!hebrewTranslations.contains(t))
                    PopupMenuItem(value: t, child: Text(t)),
              ],
            ),
          PopupMenuButton<String>(
            tooltip: context.l10n.translationTooltip,
            initialValue: settings.translation,
            onSelected: ref.read(settingsProvider.notifier).setTranslation,
            itemBuilder: (_) => translationMenuItems(
              context,
              translations ?? [settings.translation],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Center(child: Text(settings.translation)),
            ),
          ),
        ],
      ),
      // Chapters change by swiping. Screen reader users get the same two
      // actions from the actions menu, since a swipe is hard to do with one.
      body: Semantics(
        customSemanticsActions: {
          if (prev != null)
            CustomSemanticsAction(label: context.l10n.previousChapter): () =>
                _go(prev),
          if (next != null)
            CustomSemanticsAction(label: context.l10n.nextChapter): () =>
                _go(next),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragEnd: _onSwipe,
          child: Column(
            children: [
              Expanded(
                child: AsyncValueView<List<Verse>>(
                  value: verses,
                  errorMessage: context.l10n.errorChapter,
                  onRetry: () {
                    ref.invalidate(bibleRepositoryProvider);
                    ref.invalidate(chapterProvider(loc));
                  },
                  data: (verses) =>
                      _chapterBody(verses, settings.fontScale, marks, paired),
                ),
              ),
              if (_selected != null) _selectedBar(verses.valueOrNull, marks),
            ],
          ),
        ),
      ),
    );
  }

  Widget _selectedBar(List<Verse>? verses, ChapterMarks marks) {
    final selected = _selected!;
    final v = verses?.where((v) => v.verse == selected).firstOrNull;
    final actions = ref.read(userDataActionsProvider);
    final bookmarked = marks.bookmarked.contains(selected);
    return VerseActionBar(
      bookmarked: bookmarked,
      highlighted: marks.highlights.containsKey(selected),
      hasNote: marks.notes.contains(selected),
      onBookmark: () =>
          _save(() => actions.toggleBookmark(_ref(selected), on: !bookmarked)),
      onHighlight: () => _pickHighlight(selected, marks.highlights[selected]),
      hasWordHighlights: marks.phrases.containsKey(selected),
      onHighlightWords: v == null
          ? () {}
          : () => showPhraseSheet(
              context,
              verse: v,
              style: AppTextStyles.of(context).verse,
            ),
      onNote: () => showNoteEditor(context, _ref(selected)),
      onCopy: v == null ? null : () => _copy(v),
      onShare: v == null ? null : () => _share(v),
      onClose: () => setState(() => _selected = null),
      onWords: languageOf(ref.read(settingsProvider).translation).rightToLeft
          ? () => showHebrewWordSheet(
              context,
              book: widget.book,
              chapter: widget.chapter,
              verse: selected,
            )
          : null,
    );
  }

  Widget _chapterBody(
    List<Verse> verses,
    double scale,
    ChapterMarks marks,
    Map<int, List<Verse>>? paired,
  ) {
    if (verses.isEmpty) {
      return Center(
        child: Padding(
          padding: AppSpacing.screen,
          child: Text(context.l10n.noChapterText, textAlign: TextAlign.center),
        ),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _positionOnce());

    final styles = AppTextStyles.of(context);
    final verseStyle = styles.verse.copyWith(
      fontSize: styles.verse.fontSize! * scale,
    );
    final numberStyle = styles.verseNumber.copyWith(
      fontSize: styles.verseNumber.fontSize! * scale,
    );
    final scheme = Theme.of(context).colorScheme;

    final children = <Widget>[];
    var expected = verses.first.verse;
    for (final v in verses) {
      // A translation may lack some verses: show a visible placeholder.
      for (var missing = expected; missing < v.verse; missing++) {
        children.add(
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: AppSpacing.sm,
              start: AppSpacing.sm,
            ),
            child: Text(
              context.l10n.verseMissing(missing),
              style: verseStyle.copyWith(
                fontStyle: FontStyle.italic,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        );
      }
      expected = v.verse + 1;

      children.add(
        _tileFor(
          v,
          selected: v.verse == _selected,
          target: v.verse == widget.verse,
          highlight: marks.highlights[v.verse]?.color,
          bookmarked: marks.bookmarked.contains(v.verse),
          hasNote: marks.notes.contains(v.verse),
          phrases: marks.phrases[v.verse] ?? const [],
          scale: scale,
          verseStyle: verseStyle,
          numberStyle: numberStyle,
          paired: paired?[v.verse],
        ),
      );
    }

    // A chapter has at most 176 short verses, so building them all keeps
    // scrolling to a deep-linked verse reliable (a lazy list would not have
    // built the target yet).
    return NotificationListener<ScrollEndNotification>(
      onNotification: _onScrollEnd,
      child: SingleChildScrollView(
        controller: _scroll,
        padding: AppSpacing.screen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }
}

/// One verse. The reader keeps the same instance for a verse that did not
/// change (see `_tileFor`), so selecting a verse or saving a note rebuilds only
/// the verses that changed, not the whole chapter (Psalm 119 has 176).
@immutable
class _VerseTile extends StatelessWidget {
  const _VerseTile({
    super.key,
    required this.number,
    required this.text,
    required this.selected,
    required this.target,
    required this.targetKey,
    required this.highlight,
    required this.bookmarked,
    required this.hasNote,
    required this.segments,
    required this.rightToLeft,
    required this.scale,
    required this.verseStyle,
    required this.numberStyle,
    required this.pairedText,
    required this.onTap,
  });

  final int number;
  final String text;
  final bool selected;
  final bool target;
  final GlobalKey targetKey;
  final HighlightColor? highlight;
  final bool bookmarked;
  final bool hasNote;

  /// The verse cut at the edges of its highlighted phrases, or null if it has
  /// none.
  final List<VerseSegment>? segments;

  /// True for Hebrew: laid out right to left in a font that has the vowel
  /// points and cantillation marks.
  final bool rightToLeft;
  final double scale;
  final TextStyle verseStyle;
  final TextStyle numberStyle;

  /// The verse in the paired translation, shown beside or under a Hebrew verse.
  final String? pairedText;
  final void Function(int verse) onTap;

  /// The Hebrew verse with its paired translation: under it on a phone, beside
  /// it (Hebrew on the right) on a wide screen, so the two stay level.
  Widget _withPaired(BuildContext context, Widget hebrew) {
    final text = pairedText;
    if (text == null) return hebrew;
    final english = Text(
      text,
      textDirection: TextDirection.ltr,
      style: verseStyle.copyWith(
        fontSize: (verseStyle.fontSize ?? 18) * 0.9,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
    if (MediaQuery.sizeOf(context).width >= 720) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        textDirection: TextDirection.rtl,
        children: [
          Expanded(child: hebrew),
          const SizedBox(width: AppSpacing.lg),
          Expanded(child: english),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        hebrew,
        const SizedBox(height: AppSpacing.xs),
        english,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Own paint layer: tapping a verse repaints it, not the whole chapter.
    return RepaintBoundary(
      child: Semantics(
        button: true,
        selected: selected,
        // Read the verse as one phrase: "Verse 16: For God so loved...".
        label: [
          context.l10n.verseSemantics(number, text),
          ?pairedText,
          if (bookmarked) context.l10n.hasBookmark,
          if (hasNote) context.l10n.hasNote,
        ].join(', '),
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => onTap(number),
          child: Container(
            key: target ? targetKey : null,
            margin: const EdgeInsetsDirectional.only(bottom: AppSpacing.sm),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? scheme.primaryContainer
                  : target
                  ? scheme.secondaryContainer
                  : highlight == null
                  ? null
                  : highlightBackground(
                      highlight!,
                      Theme.of(context).brightness,
                    ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: _withPaired(
              context,
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '$number ', style: numberStyle),
                    if (segments == null)
                      TextSpan(text: text)
                    else
                      for (final s in segments!)
                        TextSpan(
                          text: s.text,
                          style: s.color == null
                              ? null
                              : TextStyle(
                                  backgroundColor: highlightBackground(
                                    s.color!,
                                    Theme.of(context).brightness,
                                  ),
                                ),
                        ),
                    if (bookmarked)
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Icon(
                          Icons.bookmark,
                          size: 16 * scale,
                          color: scheme.primary,
                        ),
                      ),
                    if (hasNote)
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Icon(
                          Icons.sticky_note_2,
                          size: 16 * scale,
                          color: scheme.primary,
                        ),
                      ),
                  ],
                ),
                textDirection: rightToLeft ? TextDirection.rtl : null,
                style: rightToLeft
                    ? verseStyle.copyWith(
                        fontFamily: hebrewFontFamily,
                        fontSize: (verseStyle.fontSize ?? 18) * 1.15,
                        height: 1.9,
                      )
                    : verseStyle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
