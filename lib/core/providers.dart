import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/bible_repository.dart';
import 'data/hebrew_repository.dart';
import 'data/languages.dart';
import 'settings/settings.dart';

/// Riverpod 3 retries a failed provider on its own, hiding the error for
/// several seconds. The screens already show the error with a Try again
/// button, so automatic retries are turned off: pass this to every
/// `ProviderScope`.
Duration? noAutomaticRetry(int retryCount, Object error) => null;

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
  'LSG': 'Louis Segond (1910)',
  'PGR': 'Perret-Gentil et Rilliet (1866)',
  'WLC': 'Westminster Leningrad Codex (Hebrew, Old Testament)',
  'RV1909': 'Reina-Valera (1909)',
};

String translationName(String code) => translationNames[code] ?? code;

/// The language of the selected translation. Book names follow it.
final languageProvider = Provider<BibleLanguage>(
  (ref) => languageOf(ref.watch(settingsProvider.select((s) => s.translation))),
);

/// Word-by-word Hebrew data. Opened the first time a Hebrew word is looked up.
final hebrewRepositoryProvider = FutureProvider<HebrewRepository>(
  (ref) => SqliteHebrewRepository.open(),
);
