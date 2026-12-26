import 'package:flutter/foundation.dart';

/// One word of the Hebrew text, with what the Open Scriptures Hebrew Bible
/// says about it.
@immutable
class HebrewWord {
  const HebrewWord({
    required this.position,
    required this.surface,
    required this.trail,
    required this.lemma,
    required this.strongs,
    required this.morph,
  });

  factory HebrewWord.fromMap(Map<String, Object?> m) => HebrewWord(
    position: m['position']! as int,
    surface: m['surface']! as String,
    trail: m['trail']! as String,
    lemma: m['lemma']! as String,
    strongs: m['strongs'] as String?,
    morph: m['morph']! as String,
  );

  /// 1-based place in the verse.
  final int position;

  /// The word as written, vowel points and accents included.
  final String surface;

  /// What follows the word in the text: a maqqef, or the end of the verse.
  final String trail;

  /// The OSHB lemma code, e.g. `b/7225` (prefix letters and Strong's number).
  final String lemma;

  /// Strong's number of the word itself, e.g. `H7225`, or null for a bare
  /// prefix such as "to" or "in".
  final String? strongs;

  /// The OSHB grammar code, e.g. `HR/Ncfsa`.
  final String morph;

  @override
  bool operator ==(Object other) =>
      other is HebrewWord &&
      other.position == position &&
      other.surface == surface &&
      other.strongs == strongs &&
      other.morph == morph;

  @override
  int get hashCode => Object.hash(position, surface, strongs, morph);
}

/// An entry of Strong's Hebrew dictionary (1894, public domain).
@immutable
class LexiconEntry {
  const LexiconEntry({
    required this.strongs,
    required this.lemma,
    required this.transliteration,
    required this.pronunciation,
    required this.language,
    required this.derivation,
    required this.definition,
    required this.kjv,
  });

  factory LexiconEntry.fromMap(Map<String, Object?> m) => LexiconEntry(
    strongs: m['strongs']! as String,
    lemma: (m['lemma'] as String?) ?? '',
    transliteration: (m['xlit'] as String?) ?? '',
    pronunciation: (m['pron'] as String?) ?? '',
    language: (m['language'] as String?) ?? 'heb',
    derivation: (m['derivation'] as String?) ?? '',
    definition: (m['definition'] as String?) ?? '',
    kjv: (m['kjv'] as String?) ?? '',
  );

  final String strongs;

  /// The dictionary form, with vowel points.
  final String lemma;
  final String transliteration;
  final String pronunciation;

  /// `heb` or `arc`.
  final String language;

  /// Where the word comes from, in Strong's words.
  final String derivation;

  /// What it means, in Strong's words.
  final String definition;

  /// How the King James Version translates it.
  final String kjv;
}

/// A verse where a Strong's number occurs.
typedef HebrewOccurrence = ({int book, int chapter, int verse});
