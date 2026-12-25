import 'package:elohim_vaani/core/data/books.dart';
import 'package:elohim_vaani/core/data/chapter_navigation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('previous/next stay inside a book', () {
    expect(nextChapter(19, 23), (book: 19, chapter: 24));
    expect(previousChapter(19, 23), (book: 19, chapter: 22));
  });

  test('next crosses into the following book', () {
    expect(nextChapter(1, 50), (book: 2, chapter: 1));
    expect(nextChapter(39, 4), (book: 40, chapter: 1)); // Malachi -> Matthew
  });

  test('previous crosses into the last chapter of the preceding book', () {
    expect(previousChapter(2, 1), (book: 1, chapter: 50));
    expect(previousChapter(40, 1), (book: 39, chapter: 4));
  });

  test('there is nothing before Genesis 1 or after Revelation 22', () {
    expect(previousChapter(1, 1), isNull);
    expect(nextChapter(66, 22), isNull);
  });

  test('walking the whole Bible visits every chapter exactly once', () {
    var count = 1;
    var cur = (book: 1, chapter: 1);
    while (true) {
      final next = nextChapter(cur.book, cur.chapter);
      if (next == null) break;
      cur = next;
      count++;
    }
    expect(count, 1189);
    expect(cur, (book: 66, chapter: 22));
  });

  test('old testament count matches the book list', () {
    expect(bookById(oldTestamentBookCount).name, 'Malachi');
    expect(bookById(oldTestamentBookCount + 1).name, 'Matthew');
  });
}
