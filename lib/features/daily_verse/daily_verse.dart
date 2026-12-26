import 'package:flutter/services.dart';

import '../../core/data/languages.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../core/clock.dart';
import '../../core/data/bible_repository.dart';
import '../../core/data/books.dart';
import '../../core/models/verse.dart';
import '../../core/providers.dart';
import '../../core/backgrounds/verse_backgrounds.dart';
import '../share/share_sheet.dart';
import '../share/verse_card.dart';
import '../../core/settings/reading_position.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/context_l10n.dart';
import '../../core/widgets/async_value_view.dart';
import 'verse_list.dart';

/// The reference for [date]: the same for everyone on a given calendar day,
/// with no server. Only the year, month and day of [date] matter.
DailyReference referenceForDate(DateTime date) {
  final days = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(1970)).inDays;
  return dailyReferences[days % dailyReferences.length];
}

/// A daily reference together with its text in one translation.
class DailyPassage {
  const DailyPassage(this.reference, this.verses);

  final DailyReference reference;
  final List<Verse> verses;

  String get translation => verses.first.translation;

  /// The verses joined into one paragraph.
  String get text => verses.map((v) => v.text).join(' ');

  /// For example `Psalms 23:1-3 (BSB)`.
  String get label =>
      '${reference.labelIn(languageOf(translation))} ($translation)';

  /// The text used for copying and sharing.
  String get shareText => '$text\n— $label';
}

/// Loads [reference] in [translation]. Null if the translation lacks it.
Future<DailyPassage?> loadPassage(
  BibleRepository repo,
  DailyReference reference,
  String translation,
) async {
  final chapter = await repo.chapter(
    translation: translation,
    book: reference.book,
    chapter: reference.chapter,
  );
  final verses = [
    for (final v in chapter)
      if (v.verse >= reference.firstVerse && v.verse <= reference.lastVerse) v,
  ];
  return verses.isEmpty ? null : DailyPassage(reference, verses);
}

/// Today's passage in the selected translation.
final dailyPassageProvider = FutureProvider<DailyPassage?>((ref) async {
  final today = ref.watch(todayProvider);
  final translation = ref.watch(settingsProvider.select((s) => s.translation));
  final repo = await ref.watch(bibleRepositoryProvider.future);
  // The Hebrew text numbers some verses differently, so the verse of the day
  // is shown in the default translation while Hebrew is selected.
  return loadPassage(
    repo,
    referenceForDate(today),
    translationOrFallback(translation, defaultTranslation),
  );
});

class DailyVerseScreen extends ConsumerWidget {
  const DailyVerseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final passage = ref.watch(dailyPassageProvider);
    final scale = ref.watch(settingsProvider.select((s) => s.fontScale));
    final last = ref.watch(readingPositionProvider);
    final styles = AppTextStyles.of(context);
    final showPicture = ref.watch(
      settingsProvider.select((s) => s.verseBackground),
    );
    final today = ref.watch(todayProvider);

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.verseOfTheDay)),
      body: AsyncValueView<DailyPassage?>(
        value: passage,
        errorMessage: context.l10n.errorVerse,
        onRetry: () {
          ref.invalidate(bibleRepositoryProvider);
          ref.invalidate(dailyPassageProvider);
        },
        data: (p) => p == null
            ? Center(
                child: Padding(
                  padding: AppSpacing.screen,
                  child: Text(
                    context.l10n.verseUnavailable,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: AppSpacing.screen,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: AppSpacing.lg),
                        if (showPicture)
                          VerseCard(
                            text: p.text,
                            background: backgroundFor(today),
                            textScale: scale,
                          )
                        else
                          Text(
                            p.text,
                            textAlign: TextAlign.center,
                            style: styles.verse.copyWith(fontSize: 22 * scale),
                          ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          p.label,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: AppSpacing.sm,
                          children: [
                            FilledButton.tonalIcon(
                              onPressed: () => _copy(context, p),
                              icon: const Icon(Icons.copy),
                              label: Text(context.l10n.copy),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: () => _share(context, p),
                              icon: const Icon(Icons.share),
                              label: Text(context.l10n.share),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextButton(
                          onPressed: () => context.go(
                            AppRoutes.chapter(
                              p.reference.book,
                              p.reference.chapter,
                              verse: p.reference.firstVerse,
                            ),
                          ),
                          child: Text(context.l10n.readInContext),
                        ),
                        if (last != null)
                          TextButton(
                            onPressed: () => context.go(
                              AppRoutes.chapter(
                                last.book,
                                last.chapter,
                                resume: true,
                              ),
                            ),
                            child: Text(
                              context.l10n.continueReading(
                                bookName(last.book, languageOf(p.translation)),
                                last.chapter,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Future<void> _copy(BuildContext context, DailyPassage p) async {
    await Clipboard.setData(ClipboardData(text: p.shareText));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.copied),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _share(BuildContext context, DailyPassage p) => showShareSheet(
    context,
    ShareContent(text: p.text, reference: p.label, shareText: p.shareText),
  );
}
