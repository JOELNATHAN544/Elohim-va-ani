import 'dart:io';
import 'dart:typed_data';

/// Installs the bundled Bible database into app storage and keeps it current.
///
/// The content version is the SQLite `user_version` stored in the database
/// header. `tools/build_bible_db.py` bumps it on every build and writes the same
/// number to `assets/db/content_version.txt`, so the app can learn the bundled
/// version without loading the whole (multi-megabyte) asset.
class BibleDbInstaller {
  const BibleDbInstaller._();

  static const _magic = 'SQLite format 3\u0000';
  static const _userVersionOffset = 60;
  static const _headerSize = 100;

  /// Reads `user_version` from the first 100 bytes of a SQLite file.
  /// Returns null if [header] is not a SQLite database header.
  static int? userVersionFromHeader(List<int> header) {
    if (header.length < _headerSize) return null;
    for (var i = 0; i < _magic.length; i++) {
      if (header[i] != _magic.codeUnitAt(i)) return null;
    }
    return ByteData.sublistView(
      Uint8List.fromList(header.sublist(0, _headerSize)),
    ).getUint32(_userVersionOffset, Endian.big);
  }

  /// Content version of the database at [path], or null if the file is missing,
  /// unreadable or not a SQLite database.
  static Future<int?> installedVersion(String path) async {
    final file = File(path);
    if (!await file.exists()) return null;
    RandomAccessFile? raf;
    try {
      raf = await file.open();
      return userVersionFromHeader(await raf.read(_headerSize));
    } on FileSystemException {
      return null;
    } finally {
      await raf?.close();
    }
  }

  /// True when the installed database is missing, unreadable or older than the bundled one.
  static bool needsInstall({required int? installed, required int bundled}) =>
      installed == null || installed < bundled;

  /// Writes [bytes] to [target] atomically: a temporary file is written and
  /// flushed first, then renamed over the target, so a crash can never leave a
  /// half-written database behind.
  static Future<void> install(String target, Uint8List bytes) async {
    await Directory(File(target).parent.path).create(recursive: true);
    final tmp = File('$target.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(target);
  }

  /// Deletes [path] if it exists. Used to remove the database from a location
  /// earlier builds used. Failure to delete is not an error.
  static Future<void> deleteIfExists(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // Leave it; it is only wasted space.
    }
  }

  /// Parses the text of `content_version.txt`.
  static int parseBundledVersion(String text) {
    final v = int.tryParse(text.trim());
    if (v == null || v < 1) {
      throw FormatException('Invalid content_version.txt: "${text.trim()}"');
    }
    return v;
  }
}
