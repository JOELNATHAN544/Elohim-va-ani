import 'user_data.dart';

/// Where a saved phrase highlight sits in [verseText] now, as `(start, end)`,
/// or null if it cannot be placed safely.
///
/// The saved range is used when the words there are still the saved [quote].
/// If the verse text was corrected, the quote is searched for and used only
/// when it occurs exactly once. A highlight from another translation is never
/// placed: positions mean nothing in a different text.
(int, int)? placePhrase(
  PhraseHighlight phrase,
  String verseText, {
  required String translation,
}) {
  if (phrase.translation != translation) return null;
  final quote = phrase.quote;
  if (quote.isEmpty) return null;
  final start = phrase.start;
  final end = phrase.end;
  if (start >= 0 &&
      end <= verseText.length &&
      end - start == quote.length &&
      verseText.substring(start, end) == quote) {
    return (start, end);
  }
  final first = verseText.indexOf(quote);
  if (first < 0) return null;
  if (verseText.indexOf(quote, first + 1) >= 0) return null;
  return (first, first + quote.length);
}

/// A piece of a verse: plain, or highlighted in a color.
typedef VerseSegment = ({String text, HighlightColor? color});

/// Cuts [verseText] into pieces at the edges of the placed [phrases]. Phrases
/// that cannot be placed are left out. Where two overlap, the later one wins.
List<VerseSegment> segmentVerse(
  String verseText,
  Iterable<PhraseHighlight> phrases, {
  required String translation,
}) {
  final colors = List<HighlightColor?>.filled(verseText.length, null);
  final ordered = phrases.toList()
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  for (final p in ordered) {
    final at = placePhrase(p, verseText, translation: translation);
    if (at == null) continue;
    for (var i = at.$1; i < at.$2; i++) {
      colors[i] = p.color;
    }
  }
  final segments = <VerseSegment>[];
  var from = 0;
  for (var i = 1; i <= verseText.length; i++) {
    if (i == verseText.length || colors[i] != colors[from]) {
      segments.add((text: verseText.substring(from, i), color: colors[from]));
      from = i;
    }
  }
  return segments;
}
