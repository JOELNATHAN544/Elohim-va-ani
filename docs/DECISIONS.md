# Decisions

Short log of architecture decisions. Add a new row instead of editing history.

| # | Date | Decision | Why | Revisit when |
|---|---|---|---|---|
| 1 | 2026-12-21 | Keep **`sqflite`** for SQLite access | Already in the project, simple, enough for this schema | FTS5 is missing on a supported Android version, or hand-written SQL becomes error-prone (then consider Drift or a bundled SQLite) |
| 2 | 2026-12-21 | Backend is **Firebase** (Auth + Firestore), added in Phase 4 | Fastest path to accounts and sync, generous free tier | Costs or lock-in become a problem. `SyncService` keeps the exit cheap |
| 3 | 2026-12-21 | `user.db` is **included in OS backups**; `bible.db` is excluded | Notes should survive a phone change | A privacy review disagrees |
| 4 | 2026-12-21 | **No extra database encryption** (rely on OS app sandbox and device encryption) | Content is public; notes are protected by the OS; avoids SQLCipher build complexity | An app-lock feature is requested |
| 5 | 2026-12-21 | **Minimal crash reporting**: Firebase Crashlytics, opt-in, no analytics | Needed to find crashes in beta, while keeping the app tracker-free | Never adding analytics is the default; reopen only on a clear need |
| 6 | 2026-12-21 | **Accounts and sync stay in Phase 4** | Keeps MVP 1 and 2 small. The `user.db` design (UUID, timestamps, tombstones, dirty flag) is done now so Phase 4 needs no data migration | Users ask for multi-device sync earlier |
| 7 | 2026-12-21 | User data and content live in **separate SQLite files** | A content update can never delete user data | |
| 8 | 2026-12-21 | User rows reference verses by `(book, chapter, verse)`, not by content row id | Survives content rebuilds and translation changes | |
| 9 | 2026-12-21 | Sync is **last-write-wins per row**, cursor-based polling, no real-time listeners at first | Simple, cheap, enough for single-user data | Shared notes or frequent conflicts |
| 10 | 2026-12-21 | **`material_ui`** replaces `package:flutter/material.dart` (deprecated in Flutter 3.47). The app requires Flutter >= 3.47 | The old import is deprecated; staying on it keeps analyzer notices forever | Flutter changes the migration path again |
| 11 | 2026-12-21 | **`go_router`** for navigation, with `StatefulShellRoute` for the bottom tabs | Deep links (notifications, sharing) and per-tab state with little code; maintained by the Flutter team | Navigation needs outgrow it |
| 12 | 2026-12-21 | **Android minSdk 24 (Android 7.0)**, iOS deployment target 15.0 | 24 is Flutter's default and covers nearly all devices; 15.0 is what the Flutter template sets. Revisit with the FTS5 spike | The FTS5 spike finds a problem on a supported version |
| 13 | 2026-12-21 | Reading font is **Noto Serif** (SIL Open Font License), bundled as a variable font; UI uses the platform font | Comfortable serif for long reading, free licence, no network fetch | Hebrew (Phase 3) needs its own font, which will be bundled the same way |
| 14 | 2026-12-21 | App icon and splash are **generated placeholders** (`tools/make_placeholder_icon.py`) | Gives the app an icon now; real artwork replaces the two PNGs in `assets/branding/` and the generators are re-run | A designer provides the artwork |

## Known risks and open items

- **FTS5 on `sqflite` / old Android.** Needs a spike before MVP 2 search (see [DATA_MODEL.md](DATA_MODEL.md)).
- **Content updates.** `SqliteBibleRepository.open()` only copies the asset when no file exists, so a changed bundled DB would never replace an installed one. Add the `content_version` check before the first release that changes content.
- **Crash reporting needs the `INTERNET` permission**, so the "no network access at all" claim cannot be made once it ships in MVP 1. Wording in the store listing and privacy policy must say "network only for opt-in crash reports".
- **Hebrew licensing.** Confirm the licence of each Hebrew source (Open Scriptures, Sefaria) before bundling.
- **Apple review.** Sign in with Apple is mandatory if other social logins are offered; account deletion must be in-app.
