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
    expect(await repo.translations(), [
      'BBE',
      'BSB',
      'KJV',
      'LSG',
      'NHEB',
      'OEB',
      'PGR',
      'RV1909',
      'WLC',
    ]);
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

  test(
    'every complete translation has text in chapter 1 of every book',
    () async {
      // OEB is left out: its source has almost no Old Testament text.
      var chapters = 0;
      for (final tr in ['BBE', 'BSB', 'KJV', 'NHEB']) {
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
      expect(chapters, 264);
    },
  );

  test('OEB has the New Testament but almost no Old Testament text', () async {
    // A gap in the upstream data, not a build error (decision 22).
    for (var book = 40; book <= 66; book++) {
      final first = await repo.chapter(
        translation: 'OEB',
        book: book,
        chapter: 1,
      );
      expect(first, isNotEmpty, reason: 'OEB book $book');
    }
    // The empty rows are skipped, so the reader shows "No text found".
    expect(
      await repo.chapter(translation: 'OEB', book: 1, chapter: 1),
      isEmpty,
    );
    // Verses a modern translation leaves out are skipped too.
    final mark944 = await repo.verse(
      translation: 'BSB',
      book: 41,
      chapter: 9,
      verse: 44,
    );
    expect(mark944, isNull);
    final mark9 = await repo.chapter(translation: 'BSB', book: 41, chapter: 9);
    expect(mark9.map((v) => v.verse), isNot(contains(44)));
    expect(mark9.map((v) => v.verse), contains(43));
  });

  test('the new translations read like their sources', () async {
    final bsb = await repo.verse(
      translation: 'BSB',
      book: 43,
      chapter: 3,
      verse: 16,
    );
    expect(bsb!.text, startsWith('For God so loved the world'));
    final bbe = await repo.verse(
      translation: 'BBE',
      book: 1,
      chapter: 1,
      verse: 1,
    );
    expect(bbe!.text, startsWith('At the first God made'));
    final nheb = await repo.verse(
      translation: 'NHEB',
      book: 19,
      chapter: 23,
      verse: 1,
    );
    expect(nheb!.text, contains('shepherd'));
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
