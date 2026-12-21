# Roadmap

## MVP 1: Read and meditate (Android + iOS)
- [x] Bible database build script and bundled English texts (OEB default, KJV)
- [ ] Reader: choose book and chapter, scroll verses
- [ ] Daily verse screen
- [ ] Remember last reading position
- [ ] Font size and dark mode
- [ ] Daily verse local notification
- [ ] Opt-in crash reporting (Firebase Crashlytics)
- [ ] Content version check so a new bundled Bible DB replaces the installed one

## MVP 2: Personal study
- [ ] Spike: confirm FTS5 on the oldest supported Android, else FTS4
- [ ] Search (SQLite FTS5)
- [ ] `user.db` with UUID, timestamps and tombstones (sync-ready)
- [ ] Bookmarks and highlights
- [ ] Notes on verses
- [ ] Share a verse as text or image

## Phase 3: Hebrew study
- [ ] Hebrew Bible text with vowels (right-to-left layout)
- [ ] Parallel view: Hebrew and English
- [ ] Word-by-word meaning and transliteration
- [ ] Strong's numbers

## Phase 4: Growth
- [ ] French (Louis Segond 1910) and other languages
- [ ] Accounts and cross-device sync (Firebase Auth + Firestore, see docs/SYNC.md)
- [ ] Reading plans
- [ ] Web version
