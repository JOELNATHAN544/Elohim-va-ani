import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'sqlite_user_data_repository.dart';
import 'user_data.dart';

final userDataRepositoryProvider = FutureProvider<UserDataRepository>((
  ref,
) async {
  final repo = await SqliteUserDataRepository.open();
  ref.onDispose(repo.close);
  return repo;
});

/// Bumped after every change, so the lists below reload.
class _Revision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final userDataRevisionProvider = NotifierProvider<_Revision, int>(
  _Revision.new,
);

final bookmarksProvider = FutureProvider<List<Bookmark>>((ref) async {
  ref.watch(userDataRevisionProvider);
  return (await ref.watch(userDataRepositoryProvider.future)).bookmarks();
});

final highlightsProvider = FutureProvider<List<Highlight>>((ref) async {
  ref.watch(userDataRevisionProvider);
  return (await ref.watch(userDataRepositoryProvider.future)).highlights();
});

final phraseHighlightsProvider = FutureProvider<List<PhraseHighlight>>((
  ref,
) async {
  ref.watch(userDataRevisionProvider);
  return (await ref.watch(userDataRepositoryProvider.future))
      .phraseHighlights();
});

final notesProvider = FutureProvider<List<Note>>((ref) async {
  ref.watch(userDataRevisionProvider);
  return (await ref.watch(userDataRepositoryProvider.future)).notes();
});

/// What the user saved on the verses of one chapter, for the reader.
class ChapterMarks {
  const ChapterMarks({
    this.bookmarked = const {},
    this.highlights = const {},
    this.notes = const {},
    this.phrases = const {},
  });

  final Set<int> bookmarked;
  final Map<int, Highlight> highlights;
  final Set<int> notes;

  /// Highlighted phrases, by verse number.
  final Map<int, List<PhraseHighlight>> phrases;

  /// Equal when the same verses have the same marks. Saving the text of a note
  /// reloads the lists but changes nothing here, so the reader is not rebuilt.
  @override
  bool operator ==(Object other) =>
      other is ChapterMarks &&
      setEquals(other.bookmarked, bookmarked) &&
      setEquals(other.notes, notes) &&
      other.phrases.length == phrases.length &&
      phrases.entries.every(
        (e) =>
            phraseKey(e.value) == phraseKey(other.phrases[e.key] ?? const []),
      ) &&
      other.highlights.length == highlights.length &&
      highlights.entries.every(
        (e) => other.highlights[e.key]?.color == e.value.color,
      );

  @override
  int get hashCode => Object.hash(
    bookmarked.length,
    notes.length,
    highlights.length,
    phrases.length,
  );
}

/// A short text that is the same for the same phrase highlights, used to tell
/// whether a verse needs redrawing.
String phraseKey(List<PhraseHighlight> phrases) =>
    phrases.map((p) => '${p.id}:${p.color.name}').join(',');

typedef ChapterKey = ({int book, int chapter});

Map<int, List<PhraseHighlight>> _groupByVerse(
  List<PhraseHighlight> all,
  ChapterKey key,
) {
  final byVerse = <int, List<PhraseHighlight>>{};
  for (final p in all) {
    if (p.book == key.book && p.chapter == key.chapter) {
      (byVerse[p.verse] ??= []).add(p);
    }
  }
  return byVerse;
}

final chapterMarksProvider = Provider.family<ChapterMarks, ChapterKey>((
  ref,
  key,
) {
  return ChapterMarks(
    bookmarked: {
      for (final b in ref.watch(bookmarksProvider).value ?? <Bookmark>[])
        if (b.book == key.book && b.chapter == key.chapter) b.verse,
    },
    highlights: {
      for (final h in ref.watch(highlightsProvider).value ?? <Highlight>[])
        if (h.book == key.book && h.chapter == key.chapter) h.verse: h,
    },
    phrases: _groupByVerse(
      ref.watch(phraseHighlightsProvider).value ?? <PhraseHighlight>[],
      key,
    ),
    notes: {
      for (final n in ref.watch(notesProvider).value ?? <Note>[])
        if (n.book == key.book && n.chapter == key.chapter) n.verse,
    },
  );
});

/// Changes the user's saved data and refreshes the lists.
class UserDataActions {
  UserDataActions(this._ref);

  final Ref _ref;

  Future<UserDataRepository> get _repo =>
      _ref.read(userDataRepositoryProvider.future);

  void _changed() => _ref.read(userDataRevisionProvider.notifier).bump();

  Future<void> toggleBookmark(VerseRef ref, {required bool on}) async {
    final repo = await _repo;
    if (on) {
      await repo.addBookmark(ref);
    } else {
      for (final b in await repo.bookmarks()) {
        if (b.ref == ref) await repo.delete(UserItemKind.bookmark, b.id);
      }
    }
    _changed();
  }

  /// Sets the color, or removes the highlight when [color] is null.
  Future<void> setHighlight(VerseRef ref, HighlightColor? color) async {
    final repo = await _repo;
    if (color != null) {
      await repo.setHighlight(ref, color);
    } else {
      for (final h in await repo.highlights()) {
        if (h.ref == ref) await repo.delete(UserItemKind.highlight, h.id);
      }
    }
    _changed();
  }

  Future<void> addPhrase(
    VerseRef ref, {
    required String translation,
    required int start,
    required int end,
    required String quote,
    required HighlightColor color,
  }) async {
    await (await _repo).addPhraseHighlight(
      ref,
      translation: translation,
      start: start,
      end: end,
      quote: quote,
      color: color,
    );
    _changed();
  }

  /// Takes off every phrase highlight on a verse in [translation].
  Future<void> clearPhrases(VerseRef ref, String translation) async {
    final repo = await _repo;
    for (final p in await repo.phraseHighlights()) {
      if (p.ref == ref && p.translation == translation) {
        await repo.delete(UserItemKind.phrase, p.id);
      }
    }
    _changed();
  }

  Future<void> saveNote(VerseRef ref, String body) async {
    await (await _repo).saveNote(ref, body);
    _changed();
  }

  Future<void> delete(UserItemKind kind, String id) async {
    await (await _repo).delete(kind, id);
    _changed();
  }

  Future<void> restore(UserItemKind kind, String id) async {
    await (await _repo).restore(kind, id);
    _changed();
  }
}

final userDataActionsProvider = Provider<UserDataActions>(UserDataActions.new);
