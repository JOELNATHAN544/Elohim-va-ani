import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef VerseAddress = ({int chapter, int verse});

/// Where a Hebrew verse is in the English Bible. The two number some verses
/// differently (Psalm titles count as verse 1 in Hebrew; Joel 3 and Malachi 3
/// are split differently), so the verses are matched through this map, built
/// from OSHB's `VerseMap.xml` (see docs/HEBREW_SOURCES.md).
class VerseMap {
  const VerseMap._(this._differing, this._claimed);

  /// A map in which every verse has the same number in both Bibles.
  static const identity = VerseMap._({}, {});

  /// Reads `assets/data/verse_map.csv`: book, Hebrew chapter, Hebrew verse,
  /// English chapter, English verse, one row for each verse that differs.
  factory VerseMap.parse(String csv) {
    final differing = <(int, int, int), List<VerseAddress>>{};
    final lines = csv.split('\n');
    for (final line in lines.skip(1)) {
      if (line.trim().isEmpty) continue;
      final f = line.trim().split(',').map(int.parse).toList();
      differing.putIfAbsent((f[0], f[1], f[2]), () => []).add((
        chapter: f[3],
        verse: f[4],
      ));
    }
    return VerseMap._(differing, {
      for (final e in differing.entries)
        for (final a in e.value) (e.key.$1, a.chapter, a.verse),
    });
  }

  final Map<(int, int, int), List<VerseAddress>> _differing;

  /// English verses that a listed Hebrew verse points at (book, chapter, verse).
  final Set<(int, int, int)> _claimed;

  /// The English verses for Hebrew [book] [chapter]:[verse].
  ///
  /// A Hebrew verse that is not listed has the same number in English, unless
  /// a listed verse already points there. That is a Psalm title: Hebrew verse 1
  /// is the title, which English prints unnumbered, and Hebrew verse 2 is
  /// English verse 1. The title then has no English verse, so it is shown
  /// alone instead of repeating verse 1.
  List<VerseAddress> englishFor(int book, int chapter, int verse) {
    final listed = _differing[(book, chapter, verse)];
    if (listed != null) return listed;
    if (_claimed.contains((book, chapter, verse))) return const [];
    return [(chapter: chapter, verse: verse)];
  }

  /// The English chapters that hold the verses of Hebrew [book] [chapter]
  /// (with [verses] verses).
  Set<int> englishChapters(int book, int chapter, Iterable<int> verses) => {
    for (final v in verses)
      for (final e in englishFor(book, chapter, v)) e.chapter,
  };
}

/// The bundled Hebrew-to-English verse map.
final verseMapProvider = FutureProvider<VerseMap>((ref) async {
  return VerseMap.parse(
    await rootBundle.loadString('assets/data/verse_map.csv'),
  );
});
