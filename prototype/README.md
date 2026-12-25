# HTML prototype

A static prototype of the app: every screen from [docs/SCREENS.md](../docs/SCREENS.md), the flows between them, and the shared states. It uses vanilla HTML, CSS and JavaScript, with no build step and no dependencies. All text and user data are **sample data**.

## Run it

Serve the repository root, not only this folder. The prototype uses the shared assets in `../assets/` (the Noto Serif font and the app icon).

```bash
# from the repository root
python3 -m http.server 8000
# open http://localhost:8000/prototype/
```

## Files

| File | What it holds |
|---|---|
| `index.html` | Page shell, the prototype menu (screens, state demos, reset), and the load order of the other files |
| `styles.css`, `styles-*.css` | Light and dark themes from the seed `#1F3A5F`, layout, components |
| `app-*.js` | Hash router, screens, flows, and prototype-only behaviour. The files share one scope and load in order |
| `data.js`, `data-*.js` | Sample data: books, daily list, plans, lexicon, and the sample chapters (KJV, OEB, WLC) |

## What it shows

| Screen or flow | Route or entry | Status in the app |
|---|---|---|
| Splash (launch screen) | `#/splash`, and on a cold open | Implemented |
| Reader (app bar, verses, tap to select, Previous/Next) | `#/read/:book/:chapter` | Implemented; extras In review |
| Translation switch (OEB, KJV) | Reader app bar, translation code | In review |
| Book and chapter picker | Reader app bar, book name | In review |
| Verse of the day (+ reminder) | `#/daily` | Implemented; expanded In review |
| Settings (appearance, text size, translation, reminder, privacy, account) | `#/settings` | In review |
| Not found | Any invalid route | Implemented |
| Search | Search icon at the top of the Read tab | Planned (MVP 2 preview) |
| Saved: Bookmarks, Highlights, Notes | `#/saved` | Planned (MVP 2 preview) |
| Verse actions: Bookmark, Highlight, Note, Copy, Share | Tap a verse in the reader | Planned (MVP 2 preview) |
| Note sheet, Share sheet, verse card (square or story) | Verse actions | Planned (MVP 2 preview) |
| Hebrew reading, right to left | Translation menu, `WLC` | Planned (Phase 3 preview) |
| Parallel view: Hebrew and English | Translation menu, `Parallel view` | Planned (Phase 3 preview) |
| Word study sheet and lexicon | Tap a Hebrew word, `/lexicon/:strongs` | Planned (Phase 3 preview) |
| Account (signed out and signed in views) | `#/account` | Planned (Phase 4 preview) |
| Reading plans | `#/plans`, card on the Daily tab | Planned (Phase 4 preview) |

The prototype menu lists the same screens with status labels. It also has buttons that show the shared states (reader error, daily verse error, search error, slow reader load, empty chapter, not found) and **Reset sample data**.

## Sample data

- **Books:** all 66 books, ids and chapter counts from `lib/core/data/books.dart`.
- **Bible text:** a small sample from `assets/db/bible.db`. KJV: Genesis 1, Joshua 1, Psalms 23, Psalms 119, Proverbs 3, Isaiah 41, Jeremiah 29, Matthew 11, John 3, Romans 8, Philippians 4. OEB: Psalms 23, Psalms 119, Matthew 11, John 3, Romans 8, Philippians 4. OEB has no Old Testament text outside Psalms in the database, so other chapters show the empty-chapter message, as the app does.
- **Daily verse:** the 10-reference list in `main` (`lib/features/daily_verse/daily_verse.dart`). The verse for a date is `daysSinceEpoch % 10`, the same rule as the app. The expanded list and multi-verse passages are in review (PR #67).
- **Hebrew sample:** Psalms 23 in `WLC`, from Sefaria ("Miqra according to the Masorah"). Word study entries (transliteration, lemma, gloss, Strong's number) are a sample dictionary for Psalm 23. The real app will use the WLC text (issue #43).
- **Translations:** `LSG` (Louis Segond 1910) appears in the translation menu and Settings as a Phase 4 preview. It has no sample text.
- **Saved items and plans:** a few bookmarks, highlights, notes and reading-plan days are seeded so the screens have content. **Reset sample data** brings them back.

## Prototype-only behaviour

These parts stand in for phone features:

- **Copy** uses the clipboard when the browser allows it.
- **Share as text** uses the system share sheet when the browser has one. Otherwise a snackbar says "Could not open the share sheet.", as the docs describe.
- **Share as image** draws the verse card on a canvas. It shares the image when the browser allows file sharing, or downloads a PNG.
- **Daily verse reminder** asks for permission with an in-app dialog. When the reminder is on, **Preview notification** shows a mock notification banner. Tap it to open the verse.
- **Account** sign-in is simulated with a sample account. **Export my data** downloads a JSON file. **Delete account** clears the prototype's saved items.
- **Reading plans** show sample days only. Tapping today's reading marks it complete.
- **Search** covers the sample chapters only. Typing a reference such as `John 3:16` shows the "Go to" row.
- **Prototype state** (settings, saved items, reading position, plan progress) is kept in `localStorage` under `elohim-prototype-v1`. Nothing leaves the browser.

## Notes

- The font and icon are not copied into this folder; the page loads `../assets/fonts/NotoSerif.ttf` and `../assets/branding/icon.png`. If you serve only this folder, the app still works with a fallback serif font, but the icon will not show.
- On a narrow screen (900 px or less), the app fills the window and the prototype menu opens from the **Prototype menu** bar at the top.
- No automated tests cover the prototype. The app's own checks (`flutter analyze`, `flutter test`) do not read this folder.
