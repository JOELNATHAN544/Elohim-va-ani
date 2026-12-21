import 'books.dart';

typedef ChapterRef = ({int book, int chapter});

/// The chapter before [book]:[chapter], crossing book boundaries
/// (Exodus 1 -> Genesis 50). Null at Genesis 1.
ChapterRef? previousChapter(int book, int chapter) {
  if (chapter > 1) return (book: book, chapter: chapter - 1);
  if (book > 1) return (book: book - 1, chapter: bookById(book - 1).chapters);
  return null;
}

/// The chapter after [book]:[chapter], crossing book boundaries
/// (Genesis 50 -> Exodus 1). Null at Revelation 22.
ChapterRef? nextChapter(int book, int chapter) {
  if (chapter < bookById(book).chapters) {
    return (book: book, chapter: chapter + 1);
  }
  if (book < bibleBooks.length) return (book: book + 1, chapter: 1);
  return null;
}
