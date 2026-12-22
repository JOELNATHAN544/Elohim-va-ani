import 'dart:io';
import 'dart:typed_data';

import 'package:elohim_vaani/core/data/bible_db_installer.dart';
import 'package:flutter_test/flutter_test.dart';

/// A minimal SQLite-style header with the given user_version.
Uint8List fakeDb(int version, {int length = 200}) {
  final bytes = Uint8List(length);
  const magic = 'SQLite format 3\u0000';
  for (var i = 0; i < magic.length; i++) {
    bytes[i] = magic.codeUnitAt(i);
  }
  ByteData.sublistView(bytes).setUint32(60, version, Endian.big);
  return bytes;
}

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('bible_installer_'));
  tearDown(() => dir.deleteSync(recursive: true));

  group('userVersionFromHeader', () {
    test('reads the big-endian user_version', () {
      expect(BibleDbInstaller.userVersionFromHeader(fakeDb(7)), 7);
      expect(
        BibleDbInstaller.userVersionFromHeader(fakeDb(0x01020304)),
        0x01020304,
      );
    });

    test('returns null for non-SQLite or short data', () {
      expect(BibleDbInstaller.userVersionFromHeader(Uint8List(200)), isNull);
      expect(
        BibleDbInstaller.userVersionFromHeader(fakeDb(1).sublist(0, 50)),
        isNull,
      );
    });
  });

  group('needsInstall', () {
    test('installs when missing, unreadable or older', () {
      expect(
        BibleDbInstaller.needsInstall(installed: null, bundled: 1),
        isTrue,
      );
      expect(BibleDbInstaller.needsInstall(installed: 1, bundled: 2), isTrue);
    });

    test('keeps the installed copy when equal or newer', () {
      expect(BibleDbInstaller.needsInstall(installed: 2, bundled: 2), isFalse);
      expect(BibleDbInstaller.needsInstall(installed: 3, bundled: 2), isFalse);
    });
  });

  group('install and installedVersion', () {
    test('missing file has no version', () async {
      expect(
        await BibleDbInstaller.installedVersion('${dir.path}/none.db'),
        isNull,
      );
    });

    test(
      'install writes the file, creating folders, and leaves no temp file',
      () async {
        final target = '${dir.path}/sub/bible.db';
        await BibleDbInstaller.install(target, fakeDb(1));
        expect(await BibleDbInstaller.installedVersion(target), 1);
        expect(File('$target.tmp').existsSync(), isFalse);
      },
    );

    test('a newer bundle replaces an older installed database', () async {
      final target = '${dir.path}/bible.db';
      await BibleDbInstaller.install(target, fakeDb(1));
      final installed = await BibleDbInstaller.installedVersion(target);
      expect(
        BibleDbInstaller.needsInstall(installed: installed, bundled: 2),
        isTrue,
      );
      await BibleDbInstaller.install(target, fakeDb(2));
      expect(await BibleDbInstaller.installedVersion(target), 2);
    });

    test('a corrupt installed file is treated as needing reinstall', () async {
      final target = '${dir.path}/bible.db';
      File(target).writeAsBytesSync([1, 2, 3]);
      expect(await BibleDbInstaller.installedVersion(target), isNull);
    });
  });

  group('parseBundledVersion', () {
    test('parses a number with whitespace', () {
      expect(BibleDbInstaller.parseBundledVersion('3\n'), 3);
    });

    test('rejects junk and zero', () {
      expect(
        () => BibleDbInstaller.parseBundledVersion('abc'),
        throwsFormatException,
      );
      expect(
        () => BibleDbInstaller.parseBundledVersion('0'),
        throwsFormatException,
      );
    });
  });

  test('assets/db/content_version.txt matches the bundled bible.db', () {
    final declared = BibleDbInstaller.parseBundledVersion(
      File('assets/db/content_version.txt').readAsStringSync(),
    );
    final raf = File('assets/db/bible.db').openSync();
    final header = raf.readSync(100);
    raf.closeSync();
    expect(
      BibleDbInstaller.userVersionFromHeader(header),
      declared,
      reason:
          'Rebuild with tools/build_bible_db.py so both files stay in sync.',
    );
  });
}
