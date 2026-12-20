import 'package:elohim_vaani/core/data/books.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('book list is complete and in canonical order', () {
    expect(bibleBooks.length, 66);
    for (var i = 0; i < bibleBooks.length; i++) {
      expect(bibleBooks[i].id, i + 1);
    }
    expect(bookById(1).name, 'Genesis');
    expect(bookById(19).chapters, 150);
    expect(bookById(66).name, 'Revelation');
  });
}
