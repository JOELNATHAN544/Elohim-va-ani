import 'books.dart';
import 'languages.dart';

/// Where to look. [firstBook]..[lastBook] is an inclusive range of book ids.
class SearchScope {
  const SearchScope(this.firstBook, this.lastBook);

  static const all = SearchScope(1, 66);
  static const oldTestament = SearchScope(1, oldTestamentBookCount);
  static const newTestament = SearchScope(oldTestamentBookCount + 1, 66);

  /// A single book.
  const SearchScope.book(int id) : firstBook = id, lastBook = id;

  final int firstBook;
  final int lastBook;

  @override
  bool operator ==(Object other) =>
      other is SearchScope &&
      other.firstBook == firstBook &&
      other.lastBook == lastBook;

  @override
  int get hashCode => Object.hash(firstBook, lastBook);
}

/// One verse that matches a search.
class SearchHit {
  const SearchHit({
    required this.translation,
    required this.book,
    required this.chapter,
    required this.verse,
    required this.text,
  });

  final String translation;
  final int book;
  final int chapter;
  final int verse;
  final String text;

  String get reference =>
      '${bookName(book, languageOf(translation))} $chapter:$verse';
}

final RegExp _wordPattern = RegExp(r'[\p{L}\p{N}]+', unicode: true);

/// The words in [input], lower-cased. Punctuation and operators are dropped,
/// so nothing the user types can break the search syntax.
List<String> searchWords(String input) => [
  for (final m in _wordPattern.allMatches(input)) m.group(0)!.toLowerCase(),
];

/// Builds the FTS4 `MATCH` expression for what the user typed, or null if
/// there is nothing to search for.
///
/// - Words must all appear (in any order). The last word also matches longer
///   words ("shep" finds "shepherd"), so results appear while typing.
/// - Text in double quotes is searched as an exact phrase.
String? ftsQueryFor(String input) {
  final text = input.trim();
  final words = searchWords(text);
  if (words.isEmpty) return null;
  final phrase = text.length > 1 && text.startsWith('"') && text.endsWith('"');
  if (phrase) return '"${words.join(' ')}"';
  return [
    for (var i = 0; i < words.length; i++)
      i == words.length - 1 ? '${words[i]}*' : words[i],
  ].join(' ');
}

const _accents = {
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ä': 'a',
  'ã': 'a',
  'å': 'a',
  'ç': 'c',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ñ': 'n',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'ö': 'o',
  'õ': 'o',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ý': 'y',
  'ÿ': 'y',
  'œ': 'oe',
};

/// Lower-cases and removes common Latin accents, one character for one, so
/// string positions stay the same. Used to find the matched words in a verse
/// the way the search index matched them. (`œ` becomes `o` to keep length.)
String foldForMatch(String s) {
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final c = String.fromCharCode(r);
    final f = _accents[c];
    b.write(f == null ? c : f.substring(0, 1));
  }
  return b.toString();
}

/// Ranges `[start, end)` of [text] that match one of [queryWords] (the last
/// word as a prefix, like the search itself). Sorted, not overlapping.
List<(int, int)> matchRanges(String text, List<String> queryWords) {
  if (queryWords.isEmpty) return const [];
  final folded = foldForMatch(text);
  final words = [for (final w in queryWords) foldForMatch(w)];
  final ranges = <(int, int)>[];
  for (final m in _wordPattern.allMatches(folded)) {
    final word = m.group(0)!;
    for (var i = 0; i < words.length; i++) {
      final isLast = i == words.length - 1;
      if (word == words[i] || (isLast && word.startsWith(words[i]))) {
        ranges.add((m.start, m.end));
        break;
      }
    }
  }
  return ranges;
}

/// Whether [words] appear next to each other, in order, in [text], ignoring
/// case, accents and punctuation.
bool containsPhrase(String text, List<String> words) {
  if (words.isEmpty) return false;
  final tokens = [
    for (final m in _wordPattern.allMatches(foldForMatch(text))) m.group(0)!,
  ];
  final folded = [for (final w in words) foldForMatch(w)];
  for (var i = 0; i + folded.length <= tokens.length; i++) {
    var ok = true;
    for (var j = 0; j < folded.length; j++) {
      if (tokens[i + j] != folded[j]) {
        ok = false;
        break;
      }
    }
    if (ok) return true;
  }
  return false;
}

String _normalizeName(String s) =>
    foldForMatch(s).replaceAll(RegExp(r'[^a-z0-9]'), '');

/// A place in the Bible typed as text, such as "John 3:16" or "1 Cor 13".
class BibleReference {
  const BibleReference(this.book, this.chapter, [this.verse]);

  final int book;
  final int chapter;
  final int? verse;

  /// For example `John 3:16`, with the book named in [language].
  String label([BibleLanguage language = BibleLanguage.en]) => verse == null
      ? '${bookName(book, language)} $chapter'
      : '${bookName(book, language)} $chapter:$verse';

  @override
  String toString() => label();
}

final RegExp _referencePattern = RegExp(
  r'^\s*([1-3]?\s*[a-zA-ZÀ-ÿ][a-zA-ZÀ-ÿ .]*?)\s*(\d{1,3})(?:\s*[:.]\s*(\d{1,3}))?\s*$',
);

/// Parses "John 3:16", "jn 3", "1 cor 13", "Ps 23" and similar. The book may
/// be abbreviated as long as it points to one book (or is a whole name).
/// Returns null if the text is not a reference or the chapter does not exist.
BibleReference? parseReference(String input) {
  final m = _referencePattern.firstMatch(input);
  if (m == null) return null;
  final name = _normalizeName(m.group(1)!);
  if (name.isEmpty || RegExp(r'^[1-3]$').hasMatch(name)) return null;
  final book = _findBook(name);
  if (book == null) return null;
  final chapter = int.parse(m.group(2)!);
  if (chapter < 1 || chapter > book.chapters) return null;
  final verse = m.group(3) == null ? null : int.parse(m.group(3)!);
  if (verse != null && verse < 1) return null;
  return BibleReference(book.id, chapter, verse);
}

const _aliases = {
  'ps': 19,
  'psalm': 19,
  'psa': 19,
  'jn': 43,
  'mt': 40,
  'mk': 41,
  'lk': 42,
  'gen': 1,
  'ex': 2,
  'exo': 2,
  'lev': 3,
  'num': 4,
  'deut': 5,
  'dt': 5,
  'prov': 20,
  'pr': 20,
  'isa': 23,
  'jer': 24,
  'ezek': 26,
  'dan': 27,
  'rom': 45,
  'heb': 58,
  'rev': 66,
  'phil': 50,
  'php': 50,
  'phm': 57,
};

/// Every name a book goes by: English, French and Spanish, normalized.
final List<List<String>> _namesByBook = [
  for (final b in bibleBooks)
    {
      for (final language in BibleLanguage.values)
        _normalizeName(bookName(b.id, language)),
    }.toList(),
];

BibleBook? _findBook(String name) {
  for (final b in bibleBooks) {
    if (_namesByBook[b.id - 1].contains(name)) return b;
  }
  final alias = _aliases[name];
  if (alias != null) return bookById(alias);
  if (name.length < 2) return null;
  // A prefix works when every name that starts with it belongs to one book
  // ("juan" is John, but "jud" could be Judges or Jude, so it is rejected).
  final matches = {
    for (final b in bibleBooks)
      if (_namesByBook[b.id - 1].any((n) => n.startsWith(name))) b.id,
  };
  return matches.length == 1 ? bookById(matches.first) : null;
}
