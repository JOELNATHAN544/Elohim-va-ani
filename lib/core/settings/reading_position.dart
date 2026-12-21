import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/books.dart';
import 'settings.dart';

/// Where the user stopped reading.
class ReadingPosition {
  const ReadingPosition(this.book, this.chapter, [this.scrollFraction = 0]);

  final int book;
  final int chapter;

  /// How far down the chapter, 0.0 (top) to 1.0 (bottom). A fraction, not
  /// pixels, so it still makes sense after the font size changes.
  final double scrollFraction;

  /// Null unless [book] and [chapter] exist.
  static ReadingPosition? validated(int? book, int? chapter, double? fraction) {
    if (book == null || chapter == null) return null;
    if (book < 1 || book > bibleBooks.length) return null;
    if (chapter < 1 || chapter > bookById(book).chapters) return null;
    return ReadingPosition(book, chapter, (fraction ?? 0).clamp(0.0, 1.0));
  }
}

/// The last saved reading position, or null on first launch (or if the saved
/// value is invalid).
class ReadingPositionNotifier extends Notifier<ReadingPosition?> {
  static const _bookKey = 'last_book';
  static const _chapterKey = 'last_chapter';
  static const _scrollKey = 'last_scroll';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  ReadingPosition? build() {
    final prefs = ref.read(sharedPreferencesProvider);
    return ReadingPosition.validated(
      prefs.getInt(_bookKey),
      prefs.getInt(_chapterKey),
      prefs.getDouble(_scrollKey),
    );
  }

  Future<void> save(int book, int chapter, [double scrollFraction = 0]) async {
    final pos = ReadingPosition.validated(book, chapter, scrollFraction);
    if (pos == null) return;
    state = pos;
    await _prefs.setInt(_bookKey, pos.book);
    await _prefs.setInt(_chapterKey, pos.chapter);
    await _prefs.setDouble(_scrollKey, pos.scrollFraction);
  }
}

final readingPositionProvider =
    NotifierProvider<ReadingPositionNotifier, ReadingPosition?>(
      ReadingPositionNotifier.new,
    );
