# Decisions

Short log of architecture decisions. Add a new row instead of editing history. Last updated: 2026-12-24.

| # | Date | Decision | Why | Revisit when |
|---|---|---|---|---|
| 1 | 2026-12-21 | Keep **`sqflite`** for SQLite access | Already in the project, simple, enough for this schema | FTS5 is missing on a supported Android version, or hand-written SQL becomes error-prone (then consider Drift or a bundled SQLite) |
| 2 | 2026-12-21 | Backend is **Firebase** (Auth + Firestore), added in Phase 4 | Fastest path to accounts and sync, generous free tier | Costs or lock-in become a problem. `SyncService` keeps the exit cheap |
| 3 | 2026-12-21 | `user.db` is **included in OS backups**; `bible.db` is excluded | Notes should survive a phone change | A privacy review disagrees |
| 4 | 2026-12-21 | **No extra database encryption** (rely on OS app sandbox and device encryption) | Content is public; notes are protected by the OS; avoids SQLCipher build complexity | An app-lock feature is requested |
| 5 | 2026-12-21 | ~~Minimal crash reporting: Firebase Crashlytics, opt-in, no analytics~~ **Superseded by decision 21** | | |
| 6 | 2026-12-21 | **Accounts and sync stay in Phase 4** | Keeps MVP 1 and 2 small. The `user.db` design (UUID, timestamps, tombstones, dirty flag) is done now so Phase 4 needs no data migration | Users ask for multi-device sync earlier |
| 7 | 2026-12-21 | User data and content live in **separate SQLite files** | A content update can never delete user data | |
| 8 | 2026-12-21 | User rows reference verses by `(book, chapter, verse)`, not by content row id | Survives content rebuilds and translation changes | |
| 9 | 2026-12-21 | Sync is **last-write-wins per row**, cursor-based polling, no real-time listeners at first | Simple, cheap, enough for single-user data | Shared notes or frequent conflicts |
| 10 | 2026-12-21 | **`material_ui`** replaces `package:flutter/material.dart` (deprecated in Flutter 3.47). The app requires Flutter >= 3.47 | The old import is deprecated; staying on it keeps analyzer notices forever | Flutter changes the migration path again |
| 11 | 2026-12-21 | **`go_router`** for navigation, with `StatefulShellRoute` for the bottom tabs | Deep links (notifications, sharing) and per-tab state with little code; maintained by the Flutter team | Navigation needs outgrow it |
| 12 | 2026-12-21 | **Android minSdk 24 (Android 7.0)**, iOS deployment target 15.0 | 24 is Flutter's default and covers nearly all devices; 15.0 is what the Flutter template sets. Revisit with the FTS5 spike | The FTS5 spike finds a problem on a supported version |
| 13 | 2026-12-21 | Reading font is **Noto Serif** (SIL Open Font License), bundled as a variable font; UI uses the platform font | Comfortable serif for long reading, free licence, no network fetch | Hebrew (Phase 3) needs its own font, which will be bundled the same way |
| 14 | 2026-12-21 | App icon and splash are **generated placeholders** (`tools/make_placeholder_icon.py`) | Gives the app an icon now; real artwork replaces the two PNGs in `assets/branding/` and the generators are re-run | A designer provides the artwork |
| 15 | 2026-12-24 | **Move to Riverpod 3** (`flutter_riverpod` 3.x) | It is the current line, and the upgrade is already open as PR #64 and PR #58 | The upgrade is dropped or blocked |
| 16 | 2026-12-24 | **Keep `sqflite` and run the FTS5 spike (#31) first.** If FTS5 is missing on a supported version, switch to a bundled SQLite (`sqlite3` + `sqlite3_flutter_libs`) instead of FTS4 | One SQLite engine on every device, so search code does not split in two. Refines decision 1 | The spike shows FTS5 missing on Android 7.0 or iOS 15 |
| 17 | 2026-12-24 | **Content updates stay bundled with app releases for now.** Signed over-the-air updates come later | The versioned installer is already in place and needs no server or signing keys. The app stays simple | Content changes need a faster path than store releases |
| 18 | 2026-12-24 | **Daily verse rule stays: curated local list, index = UTC days since 1970-01-01 modulo list length** | No server. The same verse for everyone on a day. Easy to test. The list grows to 365 references in #21 | The list is long enough that a yearly cycle feels repetitive |
| 20 | 2026-12-25 | **Search uses FTS4 through `sqflite`, with a slower fallback; bundled SQLite stays the escape hatch.** Supersedes the FTS4 exclusion in decision 16 | Android's system SQLite is the one we cannot choose, and FTS4 (with the `unicode61` tokenizer) exists on every Android from API 24 and on iOS, while FTS5 on older Android is uncertain and the SQLite builds differ even between development machines (this one has FTS5 but no FTS4). If the module is missing, search still works through a `LIKE` scan (case-insensitive, not accent-insensitive). Nothing in the app depends on FTS5 or on replacing the database engine | The emulator check in `integration_test` fails on a supported Android version, or the fallback is used on real devices |
| 19 | 2026-12-24 | **Docs carry a status (Implemented / In review / Planned) and roadmap items link to issues and PRs** | The docs had drifted from the code: the content version check was built but still listed as missing | Docs drift from the code again |
| 21 | 2026-12-25 | **No crash reporting SDK. The first release has no Firebase and no network permission.** Errors are only logged on the device. Removes the Crashlytics code from PR #69, the Settings switch, the `INTERNET` permission and `docs/FIREBASE.md`. Supersedes decision 5 | The app stays offline and tracker-free, there is no Firebase project to set up, and the store privacy forms are simpler (no data collected). Play Console (Android Vitals) and App Store Connect still report crashes | Beta testers cannot report crashes well enough, or crashes in the field go unfound. Re-adding is small: implement `ErrorReporter` and override `errorReporterProvider` |

## Known risks and open items

- **FTS4 on old Android.** Decision 20 relies on FTS4 being present in Android's SQLite. This is documented behaviour but not yet confirmed on a device: the check is in `integration_test/app_test.dart` and runs with the `run-integration` label (#31). If it fails, switch to bundled SQLite.
- **Daily verse list is short.** It has 10 references now, so verses repeat every 10 days. #21 brings it to 365.
- **Riverpod 3 upgrade is in review** (PR #64, PR #58). `main` is on 2.x until one merges. The docs describe the target (3.x).
- **No crash reports from users' phones.** Decision 21 removed Crashlytics, so crashes are found through Android Vitals (Play Console), App Store Connect crash logs, store reviews and beta testers. Revisit if that is too little.
- **Backup rules are not in `main` yet.** Excluding `bible.db` from OS backups and including `user.db` is in review (#25, PR #67).
- **Hebrew licensing.** Confirm the licence of each Hebrew source (Open Scriptures, Sefaria) before bundling.
- **Apple review.** Sign in with Apple is mandatory if other social logins are offered; account deletion must be in-app.
