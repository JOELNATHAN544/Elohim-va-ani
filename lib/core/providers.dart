import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/bible_repository.dart';

/// Translation shown by default. It must have the whole Bible: OEB is not used
/// because its source has almost no Old Testament text. More translations are
/// added as data, not code.
const defaultTranslation = 'BSB';

final bibleRepositoryProvider = FutureProvider<BibleRepository>(
  (ref) => SqliteBibleRepository.open(),
);

/// Translation codes available in the bundled database.
final translationsProvider = FutureProvider<List<String>>((ref) async {
  final repo = await ref.watch(bibleRepositoryProvider.future);
  return repo.translations();
});

/// Human-readable names for the known translation codes.
const Map<String, String> translationNames = {
  'BSB': 'Berean Standard Bible',
  'BBE': 'Bible in Basic English',
  'KJV': 'King James Version',
  'NHEB': 'New Heart English Bible',
  // Most of the Old Testament has no text in the source we use.
  'OEB': 'Open English Bible (New Testament only)',
};

String translationName(String code) => translationNames[code] ?? code;
