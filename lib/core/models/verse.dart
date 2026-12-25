import '../data/books.dart';
import '../data/languages.dart';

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

  String get reference =>
      '${bookName(book, languageOf(translation))} $chapter:$verse';

  /// Text, then the reference and translation: what Copy and Share send.
  String get shareText => '$text\n— $reference ($translation)';

  factory Verse.fromMap(Map<String, Object?> m) => Verse(
    translation: m['translation'] as String,
    book: m['book'] as int,
    chapter: m['chapter'] as int,
    verse: m['verse'] as int,
    text: cleanVerseText(m['text'] as String),
  );
}

/// Matches an acrostic section heading that the KJV source text puts at the
/// start of some verses (Psalm 119), such as `נ NUN. `: one Hebrew letter,
/// its Latin name in capitals, and a full stop.
final RegExp _acrosticHeading = RegExp(r'^[\u0590-\u05FF]\s+[A-Z]+\.\s*');

/// Removes source-data artifacts from verse text before it is shown, copied,
/// shared or put in a notification.
String cleanVerseText(String text) => text.replaceFirst(_acrosticHeading, '');
