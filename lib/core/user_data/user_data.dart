/// What the user saves on a verse. A verse is identified by
/// `(book, chapter, verse)`, never by a row in `bible.db`, so these survive a
/// Bible content update and work in every translation.
library;

/// Reference to one verse, independent of translation.
typedef VerseRef = ({int book, int chapter, int verse});

enum UserItemKind { bookmark, highlight, note, phrase }

/// Highlight colors. The stored name is the enum name; never rename a value.
enum HighlightColor { yellow, green, blue, pink }

class Bookmark {
  const Bookmark({
    required this.id,
    required this.book,
    required this.chapter,
    required this.verse,
    required this.createdAt,
  });

  final String id;
  final int book;
  final int chapter;
  final int verse;
  final DateTime createdAt;

  VerseRef get ref => (book: book, chapter: chapter, verse: verse);
}

class Highlight {
  const Highlight({
    required this.id,
    required this.book,
    required this.chapter,
    required this.verse,
    required this.color,
    required this.createdAt,
  });

  final String id;
  final int book;
  final int chapter;
  final int verse;
  final HighlightColor color;
  final DateTime createdAt;

  VerseRef get ref => (book: book, chapter: chapter, verse: verse);
}

/// A phrase highlighted inside a verse. It belongs to one [translation]: the
/// character range [start]..[end] is a position in that translation's text,
/// and [quote] is the highlighted words themselves, so the highlight can be
/// found again, or dropped, if the text changes (docs/DATA_MODEL.md).
class PhraseHighlight {
  const PhraseHighlight({
    required this.id,
    required this.book,
    required this.chapter,
    required this.verse,
    required this.translation,
    required this.start,
    required this.end,
    required this.quote,
    required this.color,
    required this.createdAt,
  });

  final String id;
  final int book;
  final int chapter;
  final int verse;
  final String translation;
  final int start;
  final int end;
  final String quote;
  final HighlightColor color;
  final DateTime createdAt;

  VerseRef get ref => (book: book, chapter: chapter, verse: verse);
}

class Note {
  const Note({
    required this.id,
    required this.book,
    required this.chapter,
    required this.verse,
    required this.body,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final int book;
  final int chapter;
  final int verse;
  final String body;
  final DateTime createdAt;
  final DateTime updatedAt;

  VerseRef get ref => (book: book, chapter: chapter, verse: verse);
}

/// Local store for the user's own data. Deleting only marks a row (a
/// tombstone) so that, from Phase 4, the deletion can sync to other devices.
/// Every read returns only rows that are not deleted.
abstract class UserDataRepository {
  Future<List<Bookmark>> bookmarks();

  /// Bookmarks a verse. Does nothing if it is already bookmarked.
  Future<void> addBookmark(VerseRef ref);

  Future<List<Highlight>> highlights();

  /// Highlights a verse, replacing any earlier color on the same verse.
  Future<void> setHighlight(VerseRef ref, HighlightColor color);

  Future<List<PhraseHighlight>> phraseHighlights();

  /// Highlights the words [start]..[end] of a verse in [translation]. Any
  /// earlier phrase highlight on that verse and translation that overlaps the
  /// range is replaced.
  Future<void> addPhraseHighlight(
    VerseRef ref, {
    required String translation,
    required int start,
    required int end,
    required String quote,
    required HighlightColor color,
  });

  Future<List<Note>> notes();

  /// Creates or updates the note on a verse. An empty (or blank) [body]
  /// deletes the note.
  Future<void> saveNote(VerseRef ref, String body);

  /// Marks one item deleted.
  Future<void> delete(UserItemKind kind, String id);

  /// Brings back an item deleted a moment ago (Undo). If something else now
  /// occupies the same verse, the restored item replaces it.
  Future<void> restore(UserItemKind kind, String id);

  Future<void> close();
}
