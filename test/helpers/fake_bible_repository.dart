import 'package:elohim_vaani/core/data/bible_repository.dart';
import 'package:elohim_vaani/core/data/search.dart';
import 'package:elohim_vaani/core/models/verse.dart';

/// In-memory repository for widget tests. Every chapter has [versesPerChapter]
/// verses. The first [failures] calls throw, to test error and retry states.
class FakeBibleRepository implements BibleRepository {
  FakeBibleRepository({
    this.versesPerChapter = 3,
    this.failures = 0,
    this.translationCodes = const ['BSB', 'KJV'],
    this.missingVerses = const {},
    this.hits = const [],
  });

  /// What [search] returns (before the scope filter). Tests set this.
  final List<SearchHit> hits;

  /// The arguments of every search, in order.
  final searches = <({String query, String translation, SearchScope scope})>[];
  bool failSearch = false;

  final int versesPerChapter;
  final List<String> translationCodes;

  /// Verse numbers left out of every chapter, to test gaps.
  final Set<int> missingVerses;
  int failures;
  int calls = 0;

  void _maybeFail() {
    calls++;
    if (failures > 0) {
      failures--;
      throw Exception('database unavailable');
    }
  }

  Verse _verse(String translation, int book, int chapter, int verse) => Verse(
    translation: translation,
    book: book,
    chapter: chapter,
    verse: verse,
    text: '$translation Text of $book:$chapter:$verse',
  );

  @override
  Future<List<String>> translations() async => translationCodes;

  @override
  Future<List<Verse>> chapter({
    required String translation,
    required int book,
    required int chapter,
  }) async {
    _maybeFail();
    return [
      for (var v = 1; v <= versesPerChapter; v++)
        if (!missingVerses.contains(v)) _verse(translation, book, chapter, v),
    ];
  }

  @override
  Future<Verse?> verse({
    required String translation,
    required int book,
    required int chapter,
    required int verse,
  }) async {
    _maybeFail();
    return _verse(translation, book, chapter, verse);
  }

  @override
  Future<List<SearchHit>> search({
    required String query,
    required String translation,
    SearchScope scope = SearchScope.all,
    int limit = 200,
  }) async {
    searches.add((query: query, translation: translation, scope: scope));
    if (failSearch) throw Exception('database unavailable');
    return [
      for (final h in hits)
        if (h.translation == translation &&
            h.book >= scope.firstBook &&
            h.book <= scope.lastBook)
          h,
    ];
  }
}
