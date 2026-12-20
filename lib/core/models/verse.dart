import '../data/books.dart';

/// A single verse of a given translation.
class Verse {
  const Verse({
    required this.translation,
    required this.book,
    required this.chapter,
    required this.verse,
    required this.text,
  });

  final String translation;
  final int book;
  final int chapter;
  final int verse;
  final String text;

  String get reference => '${bookById(book).name} $chapter:$verse';

  factory Verse.fromMap(Map<String, Object?> m) => Verse(
        translation: m['translation'] as String,
        book: m['book'] as int,
        chapter: m['chapter'] as int,
        verse: m['verse'] as int,
        text: m['text'] as String,
      );
}
