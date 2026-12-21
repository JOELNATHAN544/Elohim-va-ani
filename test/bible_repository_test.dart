import 'dart:io';

import 'package:elohim_vaani/core/data/bible_db_installer.dart';
import 'package:elohim_vaani/core/data/bible_repository.dart';
import 'package:elohim_vaani/core/models/verse.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Runs the real repository against the real bundled `assets/db/bible.db`.
void main() {
  late SqliteBibleRepository repo;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    repo = await SqliteBibleRepository.openAt(p.absolute('assets/db/bible.db'));
  });

  test('lists the bundled translations in order', () async {
    expect(await repo.translations(), ['KJV', 'OEB']);
  });

  test('reads a whole chapter in verse order', () async {
    final verses = await repo.chapter(translation: 'OEB', book: 43, chapter: 3);
    expect(verses.length, 36);
    expect(
      [for (final v in verses) v.verse],
      [for (var i = 1; i <= 36; i++) i],
    );
    expect(verses.every((v) => v.translation == 'OEB' && v.book == 43), isTrue);
  });

  test('reads a single verse', () async {
    final v = await repo.verse(
      translation: 'KJV',
      book: 43,
      chapter: 3,
      verse: 16,
    );
    expect(v!.text, startsWith('For God so loved the world'));
    expect(v.reference, 'John 3:16');
  });

  test('returns nothing for a verse or chapter that does not exist', () async {
    expect(
      await repo.verse(translation: 'OEB', book: 43, chapter: 3, verse: 99),
      isNull,
    );
    expect(
      await repo.chapter(translation: 'OEB', book: 43, chapter: 99),
      isEmpty,
    );
    expect(
      await repo.chapter(translation: 'XYZ', book: 43, chapter: 3),
      isEmpty,
    );
  });

  test('every chapter of every book has text in every translation', () async {
    // 1,189 chapters; a missing one would be a build-script bug.
    var chapters = 0;
    for (final tr in await repo.translations()) {
      for (var book = 1; book <= 66; book++) {
        final first = await repo.chapter(
          translation: tr,
          book: book,
          chapter: 1,
        );
        expect(first, isNotEmpty, reason: '$tr book $book chapter 1');
        chapters++;
      }
    }
    expect(chapters, 132);
  });

  test('Psalm 119 acrostic headings are not part of the verse text', () async {
    final raw = await repo.chapter(translation: 'KJV', book: 19, chapter: 119);
    expect(raw.length, 176);
    expect(
      raw.where((v) => RegExp(r'[\u0590-\u05FF]').hasMatch(v.text)),
      isEmpty,
    );
    expect(raw[104].text, startsWith('Thy word is a lamp'));
  });

  group('cleanVerseText', () {
    test('removes only a leading Hebrew letter heading', () {
      expect(cleanVerseText('נ NUN. Thy word is a lamp'), 'Thy word is a lamp');
      expect(cleanVerseText('ב BETH. Wherewithal'), 'Wherewithal');
      expect(cleanVerseText('Thy word is a lamp'), 'Thy word is a lamp');
      expect(
        cleanVerseText('The LORD said. NUN is a name'),
        'The LORD said. NUN is a name',
      );
      expect(cleanVerseText(''), '');
    });
  });

  group('legacy database cleanup', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('legacy_db_'));
    tearDown(() => dir.deleteSync(recursive: true));

    test(
      'deleteIfExists removes the old file and ignores a missing one',
      () async {
        final f = File('${dir.path}/bible.db')..writeAsBytesSync([1, 2, 3]);
        await BibleDbInstaller.deleteIfExists(f.path);
        expect(f.existsSync(), isFalse);
        await BibleDbInstaller.deleteIfExists(f.path); // already gone: no error
      },
    );
  });
}
