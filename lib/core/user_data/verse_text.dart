import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/verse.dart';
import '../providers.dart';
import '../settings/settings.dart';
import 'user_data.dart';

/// The text of one verse in the translation chosen in Settings. Saved items
/// store only the reference, so they follow the translation the user reads.
final verseTextProvider = FutureProvider.autoDispose.family<Verse?, VerseRef>((
  ref,
  r,
) async {
  final translation = ref.watch(settingsProvider.select((s) => s.translation));
  final repo = await ref.watch(bibleRepositoryProvider.future);
  return repo.verse(
    translation: translation,
    book: r.book,
    chapter: r.chapter,
    verse: r.verse,
  );
});
