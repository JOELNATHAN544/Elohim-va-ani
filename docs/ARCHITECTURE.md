# Architecture

## Principles

1. **Offline first.** The Bible is static content. It lives in a local SQLite database bundled with the app.
2. **No backend until needed.** Reading, search, bookmarks and the daily verse all work on the device.
3. **Feature folders.** Each feature (`reader`, `daily_verse`, later `search`, `bookmarks`, `hebrew_study`) owns its UI, state and logic, so 3-4 developers can work in parallel without conflicts.
4. **Add languages by data, not code.** Each translation is a value in the `translation` column, not a code branch.

## Stack

| Concern | Choice | Why |
|---|---|---|
| UI | Flutter / Dart | One codebase for Android and iOS, good RTL and Hebrew text support |
| State | Riverpod | Simple, testable, scales to a team |
| Local data | SQLite (`sqflite`) | Fast verse lookup, full-text search later (FTS5) |
| Preferences | `shared_preferences` | Font size, theme, translation |
| Notifications | `flutter_local_notifications` (Phase 1) | Daily verse reminder with no server |

## Data model

```sql
CREATE TABLE verses (
  translation TEXT NOT NULL,   -- 'OEB', 'KJV', later 'WLC', 'LSG'
  book        INTEGER NOT NULL, -- 1..66, canonical order
  chapter     INTEGER NOT NULL,
  verse       INTEGER NOT NULL,
  text        TEXT NOT NULL,
  PRIMARY KEY (translation, book, chapter, verse)
);
```

Book names and chapter counts live in code (`lib/core/data/books.dart`).

## Daily verse

A curated list of references. The verse for a date is `list[daysSinceEpoch % list.length]`, so it is the same for everyone on a given day and needs no server.

## When a backend becomes necessary

Add one only for: user accounts, syncing bookmarks/notes across devices, remote push notifications, community features. Start with a managed service (Supabase or Firebase). Move to a custom service (for example Rust with Axum) only if requirements outgrow it. The `BibleRepository` interface keeps UI code independent of where data comes from.

## Web later

Build a separate lightweight site (good for search engines) that reads the same Bible data. Share the data format and the curated lists, not the UI.
