import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../core/data/books.dart';
import '../../core/models/verse.dart';
import '../../core/providers.dart';
import '../../core/settings/reading_position.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/async_value_view.dart';

/// Starter list of (book, chapter, verse). Book ids follow lib/core/data/books.dart.
const List<(int, int, int)> _dailyReferences = [
  (43, 3, 16), // John 3:16
  (19, 23, 1), // Psalm 23:1
  (20, 3, 5), // Proverbs 3:5
  (23, 41, 10), // Isaiah 41:10
  (50, 4, 13), // Philippians 4:13
  (24, 29, 11), // Jeremiah 29:11
  (45, 8, 28), // Romans 8:28
  (6, 1, 9), // Joshua 1:9
  (19, 119, 105), // Psalm 119:105
  (40, 11, 28), // Matthew 11:28
];

/// Same verse for everyone on a given day, no server needed.
(int, int, int) referenceForDate(DateTime date) {
  final days = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(1970)).inDays;
  return _dailyReferences[days % _dailyReferences.length];
}

final dailyVerseProvider = FutureProvider<Verse?>((ref) async {
  final repo = await ref.watch(bibleRepositoryProvider.future);
  final translation = ref.watch(settingsProvider.select((s) => s.translation));
  final (book, chapter, verse) = referenceForDate(DateTime.now());
  return repo.verse(
    translation: translation,
    book: book,
    chapter: chapter,
    verse: verse,
  );
});

class DailyVerseScreen extends ConsumerWidget {
  const DailyVerseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final verse = ref.watch(dailyVerseProvider);
    final scale = ref.watch(settingsProvider.select((s) => s.fontScale));
    final last = ref.watch(readingPositionProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Verse of the day')),
      body: AsyncValueView<Verse?>(
        value: verse,
        errorMessage: 'Could not load the verse.',
        onRetry: () {
          ref.invalidate(bibleRepositoryProvider);
          ref.invalidate(dailyVerseProvider);
        },
        data: (v) => v == null
            ? const Center(
                child: Text('Verse not found. Build the Bible database first.'),
              )
            : Center(
                child: Padding(
                  padding: AppSpacing.screen,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        v.text,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.of(context).verse
                            .copyWith(fontSize: 22 * scale),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        '${v.reference} (${v.translation})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextButton(
                        onPressed: () => context.go(
                          AppRoutes.chapter(v.book, v.chapter, verse: v.verse),
                        ),
                        child: const Text('Read in context'),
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
                            'Continue reading ${bookById(last.book).name} ${last.chapter}',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
