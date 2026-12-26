/// A language a Bible translation is written in.
enum BibleLanguage {
  en('English'),
  fr('Français'),
  es('Español'),
  he('עברית', rightToLeft: true);

  const BibleLanguage(this.nativeName, {this.rightToLeft = false});

  /// The language's name in that language, shown as a heading in menus.
  final String nativeName;

  /// Whether the text is read from right to left.
  final bool rightToLeft;

  /// Languages the app's own menus are translated into. Hebrew is a language
  /// of Bible text only.
  static const List<BibleLanguage> menuLanguages = [en, fr, es];
}

/// The language of each bundled translation. A translation not listed here is
/// treated as English.
const Map<String, BibleLanguage> translationLanguages = {
  'BSB': BibleLanguage.en,
  'BBE': BibleLanguage.en,
  'KJV': BibleLanguage.en,
  'NHEB': BibleLanguage.en,
  'OEB': BibleLanguage.en,
  'LSG': BibleLanguage.fr,
  'PGR': BibleLanguage.fr,
  'RV1909': BibleLanguage.es,
  'WLC': BibleLanguage.he,
};

/// Translations that are not read like the others: no daily verse (its verse
/// numbers differ from the English Bibles) and no search (accents and vowel
/// points need their own matching).
const Set<String> hebrewTranslations = {'WLC'};

/// The translation to use where the Hebrew text cannot be used, for example
/// the verse of the day: [translation] itself, or [fallback] if it is Hebrew.
String translationOrFallback(String translation, String fallback) =>
    hebrewTranslations.contains(translation) ? fallback : translation;

BibleLanguage languageOf(String translation) =>
    translationLanguages[translation] ?? BibleLanguage.en;

/// [codes] grouped by language, in the order of [BibleLanguage], each group
/// keeping the order it came in. Languages with no translation are left out.
List<(BibleLanguage, List<String>)> groupByLanguage(Iterable<String> codes) => [
  for (final language in BibleLanguage.values)
    if (codes.any((c) => languageOf(c) == language))
      (
        language,
        [
          for (final c in codes)
            if (languageOf(c) == language) c,
        ],
      ),
];

/// How a piece of text is laid out: right to left if its first letter is
/// Hebrew, otherwise left to right. Used where the text can be in any language.
bool startsWithHebrew(String text) {
  for (final unit in text.runes) {
    if (unit >= 0x0590 && unit <= 0x05FF) return true;
    final isLetter =
        (unit >= 0x41 && unit <= 0x5A) ||
        (unit >= 0x61 && unit <= 0x7A) ||
        unit >= 0xC0;
    if (isLetter) return false;
  }
  return false;
}

/// Chapters in each Old Testament book as the Hebrew Bible numbers them. Only
/// Joel (4, English 3) and Malachi (3, English 4) differ from the English count.
const List<int> hebrewChapterCounts = [
  50,
  40,
  27,
  36,
  34,
  24,
  21,
  4,
  31,
  24,
  22,
  25,
  29,
  36,
  10,
  13,
  10,
  42,
  150,
  31,
  12,
  8,
  66,
  52,
  5,
  48,
  12,
  14,
  4,
  9,
  1,
  4,
  7,
  3,
  3,
  3,
  2,
  14,
  3,
];

/// Hebrew names of the 39 Old Testament books, in canonical order.
const List<String> hebrewBookNames = [
  'בראשית',
  'שמות',
  'ויקרא',
  'במדבר',
  'דברים',
  'יהושע',
  'שופטים',
  'רות',
  'שמואל א',
  'שמואל ב',
  'מלכים א',
  'מלכים ב',
  'דברי הימים א',
  'דברי הימים ב',
  'עזרא',
  'נחמיה',
  'אסתר',
  'איוב',
  'תהלים',
  'משלי',
  'קהלת',
  'שיר השירים',
  'ישעיהו',
  'ירמיהו',
  'איכה',
  'יחזקאל',
  'דניאל',
  'הושע',
  'יואל',
  'עמוס',
  'עובדיה',
  'יונה',
  'מיכה',
  'נחום',
  'חבקוק',
  'צפניה',
  'חגי',
  'זכריה',
  'מלאכי',
];

/// Book names in French and Spanish, in canonical order (index 0 = Genesis).
const List<String> frenchBookNames = [
  'Genèse',
  'Exode',
  'Lévitique',
  'Nombres',
  'Deutéronome',
  'Josué',
  'Juges',
  'Ruth',
  '1 Samuel',
  '2 Samuel',
  '1 Rois',
  '2 Rois',
  '1 Chroniques',
  '2 Chroniques',
  'Esdras',
  'Néhémie',
  'Esther',
  'Job',
  'Psaumes',
  'Proverbes',
  'Ecclésiaste',
  'Cantique des Cantiques',
  'Ésaïe',
  'Jérémie',
  'Lamentations',
  'Ézéchiel',
  'Daniel',
  'Osée',
  'Joël',
  'Amos',
  'Abdias',
  'Jonas',
  'Michée',
  'Nahum',
  'Habacuc',
  'Sophonie',
  'Aggée',
  'Zacharie',
  'Malachie',
  'Matthieu',
  'Marc',
  'Luc',
  'Jean',
  'Actes',
  'Romains',
  '1 Corinthiens',
  '2 Corinthiens',
  'Galates',
  'Éphésiens',
  'Philippiens',
  'Colossiens',
  '1 Thessaloniciens',
  '2 Thessaloniciens',
  '1 Timothée',
  '2 Timothée',
  'Tite',
  'Philémon',
  'Hébreux',
  'Jacques',
  '1 Pierre',
  '2 Pierre',
  '1 Jean',
  '2 Jean',
  '3 Jean',
  'Jude',
  'Apocalypse',
];

const List<String> spanishBookNames = [
  'Génesis',
  'Éxodo',
  'Levítico',
  'Números',
  'Deuteronomio',
  'Josué',
  'Jueces',
  'Rut',
  '1 Samuel',
  '2 Samuel',
  '1 Reyes',
  '2 Reyes',
  '1 Crónicas',
  '2 Crónicas',
  'Esdras',
  'Nehemías',
  'Ester',
  'Job',
  'Salmos',
  'Proverbios',
  'Eclesiastés',
  'Cantares',
  'Isaías',
  'Jeremías',
  'Lamentaciones',
  'Ezequiel',
  'Daniel',
  'Oseas',
  'Joel',
  'Amós',
  'Abdías',
  'Jonás',
  'Miqueas',
  'Nahúm',
  'Habacuc',
  'Sofonías',
  'Hageo',
  'Zacarías',
  'Malaquías',
  'Mateo',
  'Marcos',
  'Lucas',
  'Juan',
  'Hechos',
  'Romanos',
  '1 Corintios',
  '2 Corintios',
  'Gálatas',
  'Efesios',
  'Filipenses',
  'Colosenses',
  '1 Tesalonicenses',
  '2 Tesalonicenses',
  '1 Timoteo',
  '2 Timoteo',
  'Tito',
  'Filemón',
  'Hebreos',
  'Santiago',
  '1 Pedro',
  '2 Pedro',
  '1 Juan',
  '2 Juan',
  '3 Juan',
  'Judas',
  'Apocalipsis',
];
