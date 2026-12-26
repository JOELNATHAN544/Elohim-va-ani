/// Letters only: the Hebrew with vowel points, accents and joiners taken out
/// and final forms made ordinary, so a typed word matches the text however it
/// is pointed. Must give the same result as `plain_hebrew` in
/// tools/build_hebrew_db.py, which builds the column it is compared with.
String plainHebrew(String text) {
  final out = StringBuffer();
  for (final unit in text.runes) {
    if ((unit >= 0x0591 && unit <= 0x05C7) || unit == 0x034F || unit == 0x2F) {
      continue;
    }
    out.writeCharCode(_finalForms[unit] ?? unit);
  }
  return out.toString();
}

const _finalForms = {
  0x05DA: 0x05DB, // final kaf
  0x05DD: 0x05DE, // final mem
  0x05DF: 0x05E0, // final nun
  0x05E3: 0x05E4, // final pe
  0x05E5: 0x05E6, // final tsadi
};

/// Whether [text] contains a Hebrew letter.
bool hasHebrewLetter(String text) =>
    text.runes.any((u) => u >= 0x05D0 && u <= 0x05EA);

/// The Strong's number in a search such as `H430` or `h 430`, as `H430`, or
/// null if [query] is not one. The H is required: a bare number is not taken
/// for a Strong's number.
String? strongsNumberIn(String query) {
  final m = RegExp(r'^[Hh]\s*0*(\d{1,4})$').firstMatch(query.trim());
  return m == null ? null : 'H${m.group(1)}';
}
