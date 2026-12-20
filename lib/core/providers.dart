import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/bible_repository.dart';

/// Translation shown by default. More translations are added as data, not code.
const defaultTranslation = 'WEB';

final bibleRepositoryProvider = FutureProvider<BibleRepository>(
  (ref) => SqliteBibleRepository.open(),
);
