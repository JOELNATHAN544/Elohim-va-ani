import 'package:elohim_vaani/core/user_data/sqlite_user_data_repository.dart';
import 'package:elohim_vaani/core/user_data/user_data.dart';

/// In-memory [UserDataRepository] for widget tests.
class FakeUserDataRepository implements UserDataRepository {
  FakeUserDataRepository({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final _bookmarks = <Bookmark>[];
  final _highlights = <Highlight>[];
  final _notes = <Note>[];
  final _phrases = <PhraseHighlight>[];
  final _deleted = <String>{};

  bool _live(String id) => !_deleted.contains(id);

  @override
  Future<List<Bookmark>> bookmarks() async {
    final list = [
      for (final b in _bookmarks)
        if (_live(b.id)) b,
    ];
    list.sort((a, b) {
      final byBook = a.book.compareTo(b.book);
      if (byBook != 0) return byBook;
      final byChapter = a.chapter.compareTo(b.chapter);
      return byChapter != 0 ? byChapter : a.verse.compareTo(b.verse);
    });
    return list;
  }

  @override
  Future<void> addBookmark(VerseRef ref) async {
    if ((await bookmarks()).any((b) => b.ref == ref)) return;
    _bookmarks.add(
      Bookmark(
        id: SqliteUserDataRepository.newId(),
        book: ref.book,
        chapter: ref.chapter,
        verse: ref.verse,
        createdAt: _now(),
      ),
    );
  }

  @override
  Future<List<Highlight>> highlights() async => [
    for (final h in _highlights)
      if (_live(h.id)) h,
  ];

  @override
  Future<void> setHighlight(VerseRef ref, HighlightColor color) async {
    for (final h in await highlights()) {
      if (h.ref == ref) _deleted.add(h.id);
    }
    _highlights.add(
      Highlight(
        id: SqliteUserDataRepository.newId(),
        book: ref.book,
        chapter: ref.chapter,
        verse: ref.verse,
        color: color,
        createdAt: _now(),
      ),
    );
  }

  @override
  Future<List<PhraseHighlight>> phraseHighlights() async => [
    for (final p in _phrases)
      if (_live(p.id)) p,
  ];

  @override
  Future<void> addPhraseHighlight(
    VerseRef ref, {
    required String translation,
    required int start,
    required int end,
    required String quote,
    required HighlightColor color,
  }) async {
    // Like the real repository: an empty or backwards range is ignored.
    if (start < 0 || end <= start || quote.isEmpty) return;
    for (final p in await phraseHighlights()) {
      if (p.ref == ref &&
          p.translation == translation &&
          p.start < end &&
          p.end > start) {
        _deleted.add(p.id);
      }
    }
    _phrases.add(
      PhraseHighlight(
        id: SqliteUserDataRepository.newId(),
        book: ref.book,
        chapter: ref.chapter,
        verse: ref.verse,
        translation: translation,
        start: start,
        end: end,
        quote: quote,
        color: color,
        createdAt: _now(),
      ),
    );
  }

  @override
  Future<List<Note>> notes() async => [
    for (final n in _notes)
      if (_live(n.id)) n,
  ];

  @override
  Future<void> saveNote(VerseRef ref, String body) async {
    for (final n in await notes()) {
      if (n.ref == ref) _deleted.add(n.id);
    }
    if (body.trim().isEmpty) return;
    _notes.add(
      Note(
        id: SqliteUserDataRepository.newId(),
        book: ref.book,
        chapter: ref.chapter,
        verse: ref.verse,
        body: body,
        createdAt: _now(),
        updatedAt: _now(),
      ),
    );
  }

  @override
  Future<void> delete(UserItemKind kind, String id) async => _deleted.add(id);

  @override
  Future<void> restore(UserItemKind kind, String id) async =>
      _deleted.remove(id);

  @override
  Future<void> close() async {}
}
