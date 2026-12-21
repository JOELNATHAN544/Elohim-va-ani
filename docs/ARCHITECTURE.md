# Architecture

Status: **proposed, for review.** Decisions are logged in [DECISIONS.md](DECISIONS.md). Related documents:

- [DATA_MODEL.md](DATA_MODEL.md): databases, schemas, migrations, search
- [SYNC.md](SYNC.md): accounts, Firebase, sync protocol (Phase 4)
- [SECURITY_AND_PRIVACY.md](SECURITY_AND_PRIVACY.md): storage, permissions, transport, privacy

## Principles

1. **Offline first.** The Bible is static content. It lives in a local SQLite database bundled with the app.
2. **No network until needed.** Reading, search, bookmarks, notes and the daily verse all work on the device. The only network traffic before Phase 4 is opt-in crash reports and (later) content updates.
3. **Feature folders.** Each feature (`reader`, `daily_verse`, later `search`, `bookmarks`, `hebrew_study`) owns its UI, state and logic, so 3-4 developers can work in parallel without conflicts.
4. **Add languages by data, not code.** Each translation is a value in the `translation` column, not a code branch.
5. **Content and user data never share a database file.** A content update can never touch a user's notes.

## Stack

| Concern | Choice | Notes |
|---|---|---|
| UI | Flutter / Dart | One codebase for Android and iOS, good RTL and Hebrew text support |
| UI toolkit | Flutter `material_ui` (Flutter >= 3.47) | Replaces the deprecated `material.dart` import |
| Navigation | `go_router` | Deep links and per-tab state, see `lib/app/router.dart` |
| State | Riverpod | Simple, testable, scales to a team |
| Local database | SQLite via `sqflite` | Two files: `bible.db` (content) and `user.db` (user data) |
| Preferences | `shared_preferences` | Font size, theme, translation, last position, notification time |
| Secrets | `flutter_secure_storage` (Phase 4) | iOS Keychain, Android Keystore |
| Notifications | `flutter_local_notifications` + `timezone` | Daily verse, scheduled on the device, no server |
| Backend (Phase 4) | Firebase: Authentication + Cloud Firestore | See [SYNC.md](SYNC.md) |
| Crash reporting | Firebase Crashlytics, **opt-in** | No user id, no analytics SDK |
| CI | GitHub Actions | `flutter analyze` and `flutter test` on every push |

## Layers

```
UI (features/*)             screens and widgets, no I/O
   |
Riverpod providers          state, caching, dependency wiring
   |
Repository interfaces       BibleRepository, UserDataRepository, (later) SyncService
   |
Data sources                SqliteBibleRepository, SqliteUserDataRepository, (later) FirestoreRemote
```

The UI only knows repository interfaces, so adding sync or swapping a data source does not touch screens.

## How the app works at runtime

1. **First launch.** `bible.db` is copied from the app assets to the app's private storage and opened read-only. `user.db` is created empty.
2. **Content updates.** The bundled DB carries a `content_version` (see [DATA_MODEL.md](DATA_MODEL.md)). On launch, if the bundled version is newer than the installed one, the installed file is replaced. (The current code only copies when the file is missing, so this must be added before the first release that changes the content.)
3. **Reading.** A screen asks `BibleRepository` for a chapter. One indexed query returns the verses. Riverpod caches the result.
4. **Daily verse.** A curated list of references; the verse for a date is `list[daysSinceEpoch % list.length]`. It is the same for everyone on a given day and needs no server.
5. **Daily notification.** At launch (and whenever the user changes the time), the app schedules local notifications for the next ~30 days. iOS allows at most 64 pending local notifications, so the app tops the schedule up each time it opens. Android 13+ needs the `POST_NOTIFICATIONS` runtime permission.
6. **User state.** Last position and settings go to `shared_preferences`. Bookmarks, highlights and notes go to `user.db`.

## Phases and where the architecture changes

| Phase | Architecture change |
|---|---|
| MVP 1 | `bible.db`, preferences, local notifications, opt-in crash reporting |
| MVP 2 | `user.db` with FTS5 (or FTS4) search, bookmarks, highlights, notes. Rows already carry UUID, timestamps and tombstones so Phase 4 needs no data migration |
| Phase 3 | `words` and `lexicon` tables in `bible.db`, RTL rendering, parallel view |
| Phase 4 | Firebase Auth, Firestore sync of `user.db`, French and other languages, optional web build |

## Testing

- Unit tests for repositories against in-memory SQLite and for migrations (every schema version upgrades to the latest).
- Widget tests for each screen with a fake repository.
- One integration test for open app, read a chapter, see the daily verse.

## Release

- Android: App Bundle to Google Play. iOS: TestFlight, then App Store. Fastlane can drive both from CI.
- Signing keys live in CI secrets, never in the repository.
- `dev` and `prod` flavors are introduced together with Firebase.

## Web later

Build a separate lightweight site (good for search engines) that reads the same Bible data. Share the data format and the curated lists, not the UI.
