import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/bible_repository.dart';

/// Translation shown by default. More translations are added as data, not code.
const defaultTranslation = 'OEB';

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
  'OEB': 'Open English Bible',
  'KJV': 'King James Version',
};

String translationName(String code) => translationNames[code] ?? code;
