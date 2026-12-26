import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/data/books.dart';
import '../core/settings/reading_position.dart';
import '../features/daily_verse/daily_verse.dart';
import '../l10n/context_l10n.dart';
import '../features/reader/reader_screen.dart';
import '../features/saved/saved_screen.dart';
import '../features/search/search_screen.dart';
import '../features/hebrew/lexicon_screen.dart';
import '../features/settings/credits_screen.dart';
import '../features/settings/settings_screen.dart';
import 'app_shell.dart';

/// Route locations. Deep links (notifications, sharing) use these.
class AppRoutes {
  const AppRoutes._();

  static const read = '/read';
  static const daily = '/daily';
  static const saved = '/saved';
  static const search = '/search';
  static const settings = '/settings';
  static const credits = '/settings/credits';

  /// The dictionary entry for a Strong's number such as `H430`.
  static String strongs(String number) => '/strongs/$number';

  /// A chapter, optionally with one verse highlighted and scrolled into view,
  /// or (with [resume]) scrolled to where the user stopped last time.
  static String chapter(
    int book,
    int chapter, {
    int? verse,
    bool resume = false,
  }) {
    final query = [if (verse != null) 'verse=$verse', if (resume) 'resume=1'];
    return '/read/$book/$chapter${query.isEmpty ? '' : '?${query.join('&')}'}';
  }

  /// Deep link to a single verse. Redirects to [chapter] with `verse` set.
  static String verse(int book, int chapter, int verse) =>
      '/verse/$book/$chapter/$verse';
}

/// A validated chapter location.
class ChapterLocation {
  const ChapterLocation(this.book, this.chapter, [this.verse]);

  final int book;
  final int chapter;
  final int? verse;

  /// Parses route parameters. Returns null unless the book is 1..66 and the
  /// chapter exists in that book. An invalid [verse] is ignored.
  static ChapterLocation? tryParse(
    String? book,
    String? chapter, [
    String? verse,
  ]) {
    final b = int.tryParse(book ?? '');
    final c = int.tryParse(chapter ?? '');
    if (b == null || c == null || b < 1 || b > bibleBooks.length) return null;
    if (c < 1 || c > maxChapters(b)) return null;
    final v = int.tryParse(verse ?? '');
    return ChapterLocation(b, c, v != null && v >= 1 ? v : null);
  }
}

/// Builds the app's router. A function (not a global) so tests can start at
/// any location.
///
/// [lastPosition] supplies the saved reading position, used when the user
/// opens the Read tab without choosing a chapter.
GoRouter createRouter({
  String initialLocation = AppRoutes.read,
  ReadingPosition? Function()? lastPosition,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      // Full screen, above the tab bar.
      GoRoute(
        path: AppRoutes.search,
        builder: (context, state) => const SearchScreen(),
      ),
      GoRoute(
        path: '/strongs/:number',
        builder: (context, state) =>
            LexiconScreen(number: state.pathParameters['number']!),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.read,
                redirect: (context, state) {
                  // Only the bare /read tab entry; chapter URLs pass through.
                  if (state.uri.path != AppRoutes.read) return null;
                  final last = lastPosition?.call();
                  return last == null
                      ? AppRoutes.chapter(1, 1)
                      : AppRoutes.chapter(
                          last.book,
                          last.chapter,
                          resume: true,
                        );
                },
                routes: [
                  GoRoute(
                    path: ':book/:chapter',
                    builder: (context, state) {
                      final loc = ChapterLocation.tryParse(
                        state.pathParameters['book'],
                        state.pathParameters['chapter'],
                        state.uri.queryParameters['verse'],
                      );
                      if (loc == null) return const _NotFoundScreen();
                      return ReaderScreen(
                        key: ValueKey('${loc.book}:${loc.chapter}'),
                        book: loc.book,
                        chapter: loc.chapter,
                        verse: loc.verse,
                        resume: state.uri.queryParameters['resume'] == '1',
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                path: '/verse/:book/:chapter/:verse',
                redirect: (context, state) {
                  final loc = ChapterLocation.tryParse(
                    state.pathParameters['book'],
                    state.pathParameters['chapter'],
                    state.pathParameters['verse'],
                  );
                  return loc == null
                      ? AppRoutes.chapter(1, 1)
                      : AppRoutes.chapter(
                          loc.book,
                          loc.chapter,
                          verse: loc.verse,
                        );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.daily,
                builder: (context, state) => const DailyVerseScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.saved,
                builder: (context, state) => const SavedScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (context, state) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: 'credits',
                    builder: (context, state) => const CreditsScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => const _NotFoundScreen(),
  );
}

final routerProvider = Provider<GoRouter>(
  (ref) => createRouter(lastPosition: () => ref.read(readingPositionProvider)),
);

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.notFoundTitle)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(context.l10n.notFoundBody),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go(AppRoutes.read),
              child: Text(context.l10n.backToReading),
            ),
          ],
        ),
      ),
    );
  }
}
