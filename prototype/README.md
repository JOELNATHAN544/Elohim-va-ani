# Clickable prototype

A plain HTML, CSS and JavaScript mock-up of **Elohim va'ani**, built to look at
the screens and flow before (and while) the Flutter app is built. It follows
[`docs/SCREENS.md`](../docs/SCREENS.md). It is not the app and shares no code
with it.

## Open it

No build step. Either open `index.html` in a browser, or run a tiny server:

```sh
cd prototype
python3 -m http.server 8000   # then visit http://localhost:8000
```

On a narrow window (a phone) the app fills the screen; on a desktop it sits in
a phone frame with a control panel on the left.

## What you can try

- **MVP 1 / MVP 2 switch:** MVP 1 shows 3 tabs (Read, Daily, Settings). MVP 2
  adds Saved, search and the full verse actions (this is a proposal in SCREENS.md).
- Reader with book and chapter picker, translation menu, previous/next, swipe,
  tap a verse for Bookmark, Highlight (4 colors), Note, Copy, Share (text or image card).
- Verse of the day on a picture background that changes each day, with a preview of the reminder notification. The same picture is the default for "Share as image" (square or Story size). It can be turned off in Settings. The pictures here are drawn stand-ins; the real app would bundle licensed photos.
- Saved (bookmarks, highlights, notes) with swipe-to-delete and Undo.
- Search by word or reference ("John 3:16").
- Settings: theme, text size, translation, reminder time and the permission flow, crash reports.
- Phase 3 and 4 mock-ups: Hebrew parallel view with a word-study sheet, Account, Reading plans.

Saved items and settings are kept in this browser's local storage only. "Reset
the prototype" clears them.

## Sample data

Only 12 chapters have text (marked with a dot in the picker): Psalms 1, 8, 23,
46, 121; Matthew 5; John 1 and 3; Romans 8; 1 Corinthians 13; Philippians 4;
Revelation 21. Genesis 1 (KJV only) feeds the Hebrew mock-up. All 66 books and
their chapter counts are listed. Texts are **OEB** and **KJV**, both public
domain, copied from `assets/db/bible.db`.

`data.js` is generated; to change the sample chapters, query the `verses`
table of `assets/db/bible.db` (columns `translation, book, chapter, verse, text`)
and rewrite `window.SAMPLE`.

## Known problem found while building this

In the bundled `assets/db/bible.db`, **20,754 of 31,102 OEB verses have empty
text** (for example all of Genesis 1). Only 20 books are complete (Psalms,
Matthew to Romans and a few others are mostly filled in). KJV is complete. The
prototype uses only chapters that have text. This is a content issue for the
app itself and is worth fixing in `tools/build_bible_db.py` before release.
