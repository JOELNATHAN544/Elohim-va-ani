# Data model

Last updated: 2026-12-24. `bible.db` and the versioned installer are **Implemented**. `user.db` is **In review** (#32): schema, migrations and `UserDataRepository` are in the user data PR.

Two SQLite files, both opened with `sqflite`, plus preferences. Content and user data are separate on purpose: replacing the content file in an update can never destroy user data.

## 1. `bible.db` (content, read-only)

Ships in `assets/db/bible.db`, copied to app storage on first run and opened read-only. Built by `tools/build_bible_db.py`. Current content: BSB, BBE, KJV, NHEB and OEB (31,102 verses each; NHEB has 2 extra verses from different versification), content version 5, about 34 MB with the search index. Verses a translation leaves out are stored with empty text and are skipped when reading, so the reader shows its "not in this translation" note. OEB has empty text for most of the Old Testament because its source has none (decision 22).

```sql
CREATE TABLE verses (
  translation TEXT NOT NULL,    -- 'BSB', 'BBE', 'KJV', 'NHEB', 'OEB', later 'LSG'
  book        INTEGER NOT NULL, -- 1..66, canonical order
  chapter     INTEGER NOT NULL,
  verse       INTEGER NOT NULL,
  text        TEXT NOT NULL,
  PRIMARY KEY (translation, book, chapter, verse)
);
```

The primary key already serves "all verses of a chapter" and "one verse" lookups, so no extra index is needed.

### Versioning and updates

`PRAGMA user_version` holds the **content version** (an integer, bumped whenever the build script output changes). On launch:

1. Read the bundled version (stored in a small `assets/db/content_version.txt` or read from the asset with a throwaway open).
2. If the installed `bible.db` is missing or has a lower version, copy the bundled file over it (write to a temp file, then rename, so a crash cannot leave a half-written DB).

Book names and chapter counts stay in code (`lib/core/data/books.dart`).

### Search (MVP 2)

**Implemented** (#33). A virtual table over the verse text, built by `tools/build_bible_db.py` (not at runtime):

```sql
CREATE VIRTUAL TABLE verses_fts USING fts4(content="verses", matchinfo=fts3, text, tokenize=unicode61 "remove_diacritics=1");
```

It stores only the index (the text stays in `verses`), so `verses_fts.rowid` is `verses.rowid`. `unicode61` with diacritics removal makes French and accented text searchable without accents. Adding the index made the database 3.3 MB larger (7.8 MB to 11.0 MB). Queries join back to `verses` to filter by translation and book range. `tools/verify_bible_db.py` checks the index against the verses table. If a device's SQLite has no FTS4, the app falls back to a `LIKE` scan.

**Risk:** `sqflite` uses the operating system's SQLite, and its modules differ between platforms. FTS4 was chosen because it is on every supported Android and on iOS (decision 20). The check on a real device is #31 and runs in `integration_test`.

### Hebrew study (Phase 3)

Added to `bible.db`:

```sql
CREATE TABLE words (
  translation TEXT NOT NULL,    -- 'WLC' (Hebrew)
  book INTEGER NOT NULL, chapter INTEGER NOT NULL, verse INTEGER NOT NULL,
  position INTEGER NOT NULL,    -- word order inside the verse
  surface TEXT NOT NULL,        -- Hebrew with vowel points
  transliteration TEXT,
  lemma TEXT,
  strongs TEXT,                 -- 'H430'
  gloss TEXT,                   -- short English meaning
  PRIMARY KEY (translation, book, chapter, verse, position)
);
CREATE INDEX words_strongs ON words (strongs);

CREATE TABLE lexicon (
  strongs TEXT PRIMARY KEY,
  lemma TEXT, transliteration TEXT, definition TEXT
);
```

Hebrew is stored as Unicode **exactly as published** (no NFC normalisation: it reorders vowel and accent marks, and OSHB warns against it) and rendered right to left. Sources and licences: [HEBREW_SOURCES.md](HEBREW_SOURCES.md) (OSHB for words, grammar and verse map; Strong's 1894 for the lexicon). Hebrew and English verse numbers differ in about 2,000 verses, so a small verse-map table (from OSHB `VerseMap.xml`) is also needed for the parallel view.

## 2. `user.db` (user data, read/write)

Created on first run, stored in the app's support directory so it is included in OS backups (see [SECURITY_AND_PRIVACY.md](SECURITY_AND_PRIVACY.md)). Created in MVP 2 (#32), but designed now so Phase 4 sync needs no data migration.

Every table has these columns:

| Column | Purpose |
|---|---|
| `id TEXT PRIMARY KEY` | UUID v4 generated on the device. Also used as the Firestore document id, which makes sync writes idempotent |
| `created_at INTEGER` | Unix milliseconds, UTC |
| `updated_at INTEGER` | Unix milliseconds, UTC, set on every change. Used for last-write-wins |
| `deleted_at INTEGER NULL` | Tombstone. Rows are never hard-deleted, so a deletion can sync to other devices |
| `dirty INTEGER` | 1 when the row has local changes not yet pushed (used from Phase 4) |

```sql
CREATE TABLE bookmarks (
  id TEXT PRIMARY KEY, book INTEGER NOT NULL, chapter INTEGER NOT NULL, verse INTEGER NOT NULL,
  label TEXT,
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, deleted_at INTEGER, dirty INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE highlights (
  id TEXT PRIMARY KEY, book INTEGER NOT NULL, chapter INTEGER NOT NULL, verse INTEGER NOT NULL,
  color TEXT NOT NULL,
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, deleted_at INTEGER, dirty INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE notes (
  id TEXT PRIMARY KEY, book INTEGER NOT NULL, chapter INTEGER NOT NULL, verse INTEGER NOT NULL,
  body TEXT NOT NULL,
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, deleted_at INTEGER, dirty INTEGER NOT NULL DEFAULT 1
);

-- Version 2: highlights of words inside a verse (issue #72).
CREATE TABLE phrase_highlights (
  id TEXT PRIMARY KEY, book INTEGER NOT NULL, chapter INTEGER NOT NULL, verse INTEGER NOT NULL,
  translation TEXT NOT NULL,
  start_char INTEGER NOT NULL, end_char INTEGER NOT NULL,
  quote TEXT NOT NULL,
  color TEXT NOT NULL,
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, deleted_at INTEGER, dirty INTEGER NOT NULL DEFAULT 1
);
```

### Highlighting words inside a verse

- **Anchor.** A phrase highlight belongs to one translation. It stores the translation code, the character range `start_char..end_char` in that translation's verse text, and the highlighted words themselves (`quote`).
- **Other translations.** A phrase highlight is shown only in the translation it was made in, never in another one, because a position in one text means nothing in another. The whole-verse highlight (table `highlights`) is unchanged and still shows in every translation.
- **After a content update.** The saved range is used only if the words at that range are still the saved `quote`. If the verse text was corrected, the quote is searched for and used if it occurs exactly once. Otherwise the highlight is not drawn (it is kept, and still listed under Saved), so it can never land on the wrong words.
- **Overlaps.** A new phrase replaces any phrase on the same verse and translation that overlaps it. Different, non-overlapping phrases on a verse are all kept.
- **Choosing the words.** "Highlight words" in the verse actions opens a sheet with the verse in selectable text: touch and hold a word and drag the handles (the phone's own selection, which works with TalkBack and VoiceOver), then tap a color.
- **Sync (Phase 4).** Same columns and rules as the other tables (UUID, `updated_at` last-write-wins, tombstones), so it syncs the same way. The quote lets another device re-place a highlight if its text differs slightly.

Rules:

- User rows reference a verse by `(book, chapter, verse)`, **never** by a row id in `bible.db`. They survive any content rebuild and work across translations.
- Reads always filter `deleted_at IS NULL`.
- Reading plans (Phase 4) follow the same pattern.
- `user.db` is at version 2 (version 1 plus `phrase_highlights`).
- Schema changes use versioned migrations (`onUpgrade`) with a test that upgrades from every older version.

## 3. Preferences (`shared_preferences`)

`translation`, `font_scale`, `theme_mode`, `last_book`, `last_chapter`, `notify_enabled`, `notify_time`. Small values only. Never secrets.
