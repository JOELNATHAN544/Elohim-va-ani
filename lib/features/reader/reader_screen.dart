import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/books.dart';
import '../../core/models/verse.dart';
import '../../core/providers.dart';

/// Current reading position. Starts at Genesis 1.
class ReadingPosition {
  const ReadingPosition(this.book, this.chapter);

  final int book;
  final int chapter;
}

final readingPositionProvider =
    StateProvider<ReadingPosition>((ref) => const ReadingPosition(1, 1));

final chapterProvider = FutureProvider<List<Verse>>((ref) async {
  final repo = await ref.watch(bibleRepositoryProvider.future);
  final pos = ref.watch(readingPositionProvider);
  return repo.chapter(
    translation: defaultTranslation,
    book: pos.book,
    chapter: pos.chapter,
  );
});

class ReaderScreen extends ConsumerWidget {
  const ReaderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pos = ref.watch(readingPositionProvider);
    final chapter = ref.watch(chapterProvider);
    final book = bookById(pos.book);

    void setPosition(int b, int c) =>
        ref.read(readingPositionProvider.notifier).state =
            ReadingPosition(b, c);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Flexible(
              child: DropdownButton<int>(
                value: pos.book,
                isExpanded: true,
                underline: const SizedBox.shrink(),
                items: [
                  for (final b in bibleBooks)
                    DropdownMenuItem(value: b.id, child: Text(b.name)),
                ],
                onChanged: (id) => id == null ? null : setPosition(id, 1),
              ),
            ),
            const SizedBox(width: 12),
            DropdownButton<int>(
              value: pos.chapter,
              underline: const SizedBox.shrink(),
              items: [
                for (var c = 1; c <= book.chapters; c++)
                  DropdownMenuItem(value: c, child: Text('$c')),
              ],
              onChanged: (c) => c == null ? null : setPosition(pos.book, c),
            ),
          ],
        ),
      ),
      body: chapter.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not load the chapter.\n$e')),
        data: (verses) => verses.isEmpty
            ? const Center(
                child: Text('No text found. Build the Bible database first.'))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: verses.length,
                itemBuilder: (context, i) {
                  final v = verses[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${v.verse} ',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextSpan(text: v.text),
                        ],
                      ),
                      style: const TextStyle(fontSize: 18, height: 1.5),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
