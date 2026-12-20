import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/verse.dart';
import '../../core/providers.dart';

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
  final days = DateTime.utc(date.year, date.month, date.day)
      .difference(DateTime.utc(1970))
      .inDays;
  return _dailyReferences[days % _dailyReferences.length];
}

final dailyVerseProvider = FutureProvider<Verse?>((ref) async {
  final repo = await ref.watch(bibleRepositoryProvider.future);
  final (book, chapter, verse) = referenceForDate(DateTime.now());
  return repo.verse(
    translation: defaultTranslation,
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
    return Scaffold(
      appBar: AppBar(title: const Text('Verse of the day')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: verse.when(
            loading: () => const CircularProgressIndicator(),
            error: (e, _) => Text('Could not load the verse.\n$e'),
            data: (v) => v == null
                ? const Text('Verse not found. Build the Bible database first.')
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        v.text,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '${v.reference} (${v.translation})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
