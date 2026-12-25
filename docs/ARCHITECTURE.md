# Architecture

Last updated: 2026-12-25, `main` at `069ac09`. Decisions are logged in [DECISIONS.md](DECISIONS.md). All documents are listed in [docs/README.md](README.md).

## Status at a glance

| Area | Status | Where or reference |
|---|---|---|
| Bundled Bible database (OEB, KJV) and build script | Implemented | `assets/db/bible.db`, `tools/build_bible_db.py` |
| Versioned content installer (replaces an older installed database) | Implemented | `lib/core/data/bible_db_installer.dart`, PR #63 |
| Reader: book and chapter picker, verse deep link | Implemented | `lib/features/reader/reader_screen.dart`, #16 |
| Daily verse screen | Implemented (10 references now) | `lib/features/daily_verse/daily_verse.dart`, #22; the 365-reference list is #21 |
| Error handling and logging hooks | Implemented (log only) | `lib/core/errors/`, `lib/core/logging/` |
| Navigation shell, theme, unit and widget tests, CI | Implemented | `lib/app/`, `lib/core/theme/`, `test/`, `.github/workflows/ci.yml` |
| Screen map: every screen, its states, and the planned screens | Implemented (document) | [SCREENS.md](SCREENS.md) |
| Screens and flows prototype (HTML/CSS/JS, sample data) | Prototype only, not app code | [prototype/README.md](../prototype/README.md) |
| Reader extras: previous/next chapter, translation switch, saved position, settings | In review | PR #66, issues #17-#20 |
| Daily reminder, backup rules, contributor docs | In review | PR #67, issues #23, #25, #57 |
| Accessibility pass, localization scaffolding, MVP 1 test suite | In review | PR #68, issues #26, #27 |
| Opt-in crash reporting (Firebase Crashlytics) | In review | PR #69, issue #24 |
| Riverpod 3 upgrade | In review | PR #64 (Renovate), PR #58 (Dependabot) |
| `user.db`, search, bookmarks, highlights, notes, share | Planned | MVP 2, tracking #40 |
| Hebrew study | Planned | Phase 3, tracking #47 |
| Accounts, sync, French, reading plans, web | Planned | Phase 4, tracking #56 |

## Principles

1. **Offline first.** The Bible is static content. It lives in a local SQLite database bundled with the app.
2. **No network until needed.** Reading, search, bookmarks, notes and the daily verse all work on the device. The only network traffic before Phase 4 is opt-in crash reports and (later) signed content updates.
3. **Feature folders.** Each feature (`reader`, `daily_verse`, later `search`, `bookmarks`, `hebrew_study`) owns its UI, state and logic, so 3-4 developers can work in parallel without conflicts.
4. **Add languages by data, not code.** Each translation is a value in the `translation` column, not a code branch.
5. **Content and user data never share a database file.** A content update can never touch a user's notes.
6. **Docs match the code.** Every document states Implemented, In review or Planned (see [docs/README.md](README.md)).

## Stack

| Concern | Choice | Notes |
|---|---|---|
| UI | Flutter / Dart | One codebase for Android and iOS, good RTL and Hebrew text support |
| UI toolkit | Flutter `material_ui` (Flutter >= 3.47) | Replaces the deprecated `material.dart` import (decision 10) |
| Navigation | `go_router` | Deep links and per-tab state, see `lib/app/router.dart` (decision 11) |
| State | Riverpod | Target is 3.x (decision 15). `main` has 2.x until PR #64 or #58 merges |
| Local database | SQLite via `sqflite` | Two files: `bible.db` (content) and `user.db` (user data). Keep `sqflite`; see the FTS5 spike (#31, decision 16) |
| Preferences | `shared_preferences` | Font size, theme, translation, last position, notification time |
| Secrets | `flutter_secure_storage` (Phase 4) | iOS Keychain, Android Keystore |
| Notifications | `flutter_local_notifications` + `timezone` | Daily verse, scheduled on the device, no server (PR #67) |
| Backend (Phase 4) | Firebase: Authentication + Cloud Firestore | See [SYNC.md](SYNC.md) |
| Crash reporting | Firebase Crashlytics, **opt-in** | No user id, no analytics SDK (PR #69) |
| CI | GitHub Actions | Format, analyze, test, build Android and iOS; see below |

## Layers

```
UI (features/*)             screens and widgets, no I/O
   |
Riverpod providers          state, caching, dependency wiring
   |
Repository interfaces       BibleRepository, UserDataRepository (planned), SyncService (planned)
   |
Data sources                SqliteBibleRepository, SqliteUserDataRepository (planned), FirestoreRemote (planned)
```

The UI only knows repository interfaces, so adding sync or swapping a data source does not touch screens.

## Project layout

```
lib/
  main.dart                 app entry: error handlers, ProviderScope, app widget
  app/
    app.dart                MaterialApp with light and dark themes
    app_shell.dart          bottom navigation (Read, Daily, Settings)
    router.dart             go_router routes and deep links
  core/
    data/                   books list, Bible database installer, repository
    errors/                 ErrorReporter interface and global handlers
    logging/                AppLog (debug and profile builds only)
    models/                 Verse
    theme/                  seed color, text styles, spacing
    widgets/                AsyncValueView (loading, error with retry, data)
    providers.dart          bibleRepositoryProvider, default translation
  features/
    reader/                 book and chapter picker, chapter view, verse highlight
    daily_verse/            verse of the day
    settings/               placeholder screen
test/                       unit and widget tests, fake repository in test/helpers/
tools/
  build_bible_db.py         builds or extends the Bible database from CSV
  make_placeholder_icon.py  generates the placeholder icon and splash
assets/
  db/                       bible.db and content_version.txt
  fonts/                    Noto Serif and its licence
  branding/                 placeholder icon and splash images
docs/                       these documents
prototype/                  static HTML prototype of every screen (sample data)
```

## How the app works at runtime

1. **First launch.** `bible.db` is copied from the app assets to the app's private database directory and opened read-only. This is **Implemented**.
2. **Content updates.** **Implemented** in `BibleDbInstaller`. The build script bumps `PRAGMA user_version` and writes the same number to `assets/db/content_version.txt`. On launch the app reads the bundled version from that small text file, reads the installed version from the first 100 bytes of the installed database file, and replaces the installed file when it is missing, unreadable, or older. The copy writes a temporary file, flushes it, then renames it, so a crash cannot leave a half-written database. Over-the-air updates with a signature are still **Planned** (decision 17).
3. **Reading.** **Implemented.** The route `/read/:book/:chapter` carries the position, so deep links, notifications and the back button work the same way. `chapterProvider` asks `BibleRepository` for the chapter and caches the result. One primary-key query returns the verses in order. The reader builds all verses of a chapter at once (at most 176) so it can scroll to a deep-linked verse and highlight it. `AsyncValueView` shows a short error and a Retry button if the load fails.
4. **Daily verse.** **Implemented.** A curated list of references in `daily_verse.dart`. The verse for a date is `list[daysSinceEpoch % list.length]`, where the day count is in UTC. Every user sees the same verse on a given day, and no server is needed. The list has 10 references now; #21 expands it to 365.
5. **Daily notification.** **Planned** (PR #67). At launch, and when the user changes the time, the app schedules local notifications for the next ~30 days. iOS allows at most 64 pending local notifications, so the app tops up the schedule each time it opens. Android 13+ needs the `POST_NOTIFICATIONS` runtime permission, asked only when the user turns the reminder on.
6. **Settings and last position.** **In review** (PR #66, issues #19 and #20). Values go to `shared_preferences`. Until then the Settings tab is a placeholder and the reader always uses OEB.
7. **User data.** **Planned** (MVP 2). Bookmarks, highlights and notes go to `user.db`; see [DATA_MODEL.md](DATA_MODEL.md).
8. **Error handling and logging.** **Implemented.** `ErrorReporter` is an interface. The default `LogErrorReporter` writes through `AppLog`. `installGlobalErrorHandlers` runs in `main()` before `runApp`: `FlutterError.onError` reports a non-fatal error, and `PlatformDispatcher.onError` reports a fatal error and marks it handled. Widgets can override `errorReporterProvider`, which is how the opt-in Crashlytics reporter plugs in (PR #69). `AppLog` prints only in debug and profile builds and is silent in release. It must never log note text, tokens or email addresses. `AsyncValueView` never shows exception details to the user.
9. **Theme.** **Implemented.** Both light and dark themes come from one seed color (`0xFF1F3A5F`). Verse text uses the bundled Noto Serif; UI text uses the platform font. Spacing uses the `AppSpacing` scale. Tests check that text colors meet WCAG AA (4.5:1).

## Navigation

| Route | Screen |
|---|---|
| `/read` | Redirects to Genesis 1 (`/read/1/1`) |
| `/read/:book/:chapter?verse=N` | Reader. `verse` is optional and is highlighted and scrolled into view |
| `/verse/:book/:chapter/:verse` | Deep link that redirects to the chapter route with `verse` set |
| `/daily` | Verse of the day |
| `/settings` | Settings (placeholder until PR #66) |

The bottom tabs use `StatefulShellRoute.indexedStack`, so each tab keeps its own state. `ChapterLocation.tryParse` validates every route parameter; an invalid book, chapter or verse shows a not-found screen or is ignored.

## Phases and where the architecture changes

| Phase | Architecture change |
|---|---|
| MVP 1 | `bible.db` with versioned installer, preferences, local notifications (PR #67), opt-in crash reporting (PR #69) |
| MVP 2 | `user.db` with bookmarks, highlights, notes, and FTS5 search (bundled SQLite if the spike #31 shows FTS5 is missing). Rows carry UUID, timestamps and tombstones so Phase 4 needs no data migration |
| Phase 3 | `words` and `lexicon` tables in `bible.db`, RTL rendering, parallel view |
| Phase 4 | Firebase Auth, Firestore sync of `user.db`, French and other languages, optional web build |

## Testing

**Implemented** tests in `test/`:

- `bible_db_installer_test.dart`: header parsing, version compare, atomic install, and that `content_version.txt` matches the bundled database.
- `books_test.dart`: the book list is complete and in canonical order.
- `error_reporter_test.dart`: framework and uncaught async errors reach the reporter.
- `async_value_view_test.dart`: loading, error with retry, and no leaked exception details.
- `navigation_test.dart`: routes, deep links, not-found pages, tab state, daily verse opens in context.
- `theme_test.dart`: contrast, reading text styles, light and dark brightness.
- `test/helpers/fake_bible_repository.dart`: in-memory fake for widget tests.

**Planned** (#27, PR #68): repository tests against real SQLite, migrations, and one integration test for open app, read a chapter, see the daily verse.

## CI

`.github/workflows/ci.yml` runs on pushes to `main`, on every pull request, and on manual runs.

- **check**: format check, `flutter analyze`, `flutter test --coverage`, and a smoke run of `tools/build_bible_db.py` against a small CSV.
- **build-android**: debug APK on every passing PR; the APK is kept as an artifact for 7 days.
- **build-ios**: debug build without code signing on `main`, manual runs, and PRs with the `build-ios` label.

## Release

- Android: App Bundle to Google Play. iOS: TestFlight, then App Store. Fastlane can drive both from CI.
- Signing keys live in CI secrets, never in the repository.
- `dev` and `prod` flavors are introduced together with Firebase.
- Release pipeline and beta distribution: issue #29. Store readiness: issue #28.

## Web later

Build a separate lightweight site (good for search engines) that reads the same Bible data. Share the data format and the curated lists, not the UI.
