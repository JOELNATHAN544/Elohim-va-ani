# Screens

Last updated: 2026-12-24, `main` at `e841274`. This document lists every screen of the app: what it shows, what the user can do, and the states it must handle. It uses the status labels from [docs/README.md](README.md): **Implemented**, **In review**, **Planned**.

The **Planned** sections are proposals for review. They settle the open layout questions, so UI work and the HTML prototype can start. Issue numbers link to GitHub.

## Map

| Area | Screen | Route | Status | Reference |
|---|---|---|---|---|
| Launch | Splash (OS launch screen) | - | Implemented, placeholder art | `assets/branding/`, decision 14 |
| Read | Reader | `/read/:book/:chapter` | Implemented; extras In review | #16, PR #66 |
| Read | Book and chapter picker | bottom sheet on the reader | In review | #16, PR #66 |
| - | Not found | invalid routes | Implemented | `lib/app/router.dart` |
| Daily | Verse of the day | `/daily` | Implemented; expanded In review | #21, #22, PR #67 |
| Daily | Reminder notification | system notification | In review | #23, PR #67 |
| Settings | Settings | `/settings` | In review (placeholder in `main`) | #20, #23, #24, PRs #66, #67, #69 |
| Search | Search | `/search` | Planned | #34 |
| Saved | Bookmarks, Highlights, Notes | `/saved` | Planned | #35, #36, #37, #72 |
| Saved | Verse actions (copy, bookmark, highlight, note, share) | bar or sheet on the reader | Copy In review; rest Planned | #17, #35-#39 |
| Phase 3 | Hebrew reading, parallel view, word study, lexicon | reader, sheets, `/lexicon/:strongs` | Planned | #43-#46 |
| Phase 4 | Account | `/account` | Planned | #50 |
| Phase 4 | Reading plans | `/plans` | Planned | #54 |

Bottom tabs in MVP 1: **Read**, **Daily**, **Settings** (three tabs). MVP 2 proposal: **Read**, **Daily**, **Saved**, **Settings** (four tabs). Search has no bottom tab: a search icon at the top of the Read tab opens the Search screen.

## Opening the app

1. **Launch.** The OS shows the launch screen (splash) from the placeholder icon. It has no text and no controls. In the background the app loads preferences and opens `bible.db` (copies the bundled file on first run, or when the bundled file is newer). If the reminder is on, it also schedules the next notifications. **Implemented**; the reminder is **In review** (PR #67).
2. **First screen.** The Read tab opens. With a saved position, it reopens that chapter at the saved scroll position (`resume=1`). Without one, it opens Genesis 1. **In review** (PR #66); the Genesis 1 fallback is **Implemented**.
3. **Loading.** The reader and the daily verse show a centered spinner while data loads.
4. **Load error.** A short message and a **Try again** button. Exception details and stack traces never show on screen. Reader: "Could not load this chapter." Daily verse: "Could not load the verse."
5. **Not found.** For an invalid book or chapter: app bar "Not found", body "This page does not exist.", button "Back to reading". An invalid `/verse/...` link redirects to Genesis 1. **Implemented**.
6. **Verse deep link** (`/verse/:book/:chapter/:verse`). Opens the chapter, highlights the verse, and scrolls it into view (about 20% from the top). **Implemented**.

## Read tab

### Reader (`/read/:book/:chapter?verse=N&resume=1`)

Status: base **Implemented** (#16); chapter navigation, translation switcher, selection and remembered position **In review** (PR #66, #17-#19).

Layout, from top to bottom:

- **App bar.** Title button at the left: book name and chapter with a down arrow (for example "Genesis 1 ▾"). Tap it to open the picker. At the right: a search icon (magnifier) and the translation code (for example "OEB"). Tap the search icon to open the Search screen. Tap the translation code to open a menu with "OEB · Open English Bible" and "KJV · King James Version". The current choice is marked.
- **Verse list.** Scrollable, 16 px padding. Each verse has a small bold number in the primary color, then the verse text in Noto Serif, 18 × text size, line height 1.6. Row spacing is 8 px.
- **Target verse** (from a deep link or Daily "Read in context"). Tinted background, rounded corners (8 px), scrolled into view.
- **Selected verse** (after a tap). Tinted background. The bottom bar changes to the verse action bar.
- **No bottom bar.** There are no Previous and Next buttons. Chapters change by swiping (below), or by choosing a chapter from the title button. Screen reader users get "Previous chapter" and "Next chapter" in the actions menu. While a verse is selected, the verse action bar shows at the bottom.

Actions and states:

- Tap a verse to select it; tap it again to deselect. The action bar shows **Copy** and a close (X) button. Copy copies the verse text, a new line, and `— Book c:v (TRANSLATION)`. A snackbar says "Copied" for 2 seconds.
- Swipe: a fast horizontal swipe (300 px per second or more) moves to the next or previous chapter. The direction reverses for right-to-left languages.
- Switching translation keeps the book, chapter and verse. A verse missing in the chosen translation shows "N  (not in this translation)" in italic. An empty chapter shows "No text found for this chapter in the selected translation."
- Text size follows the Settings value (80% to 160%).
- Position: the app saves the chapter and the scroll fraction 400 ms after scrolling stops, and when a chapter opens.
- The action bar has Bookmark, Highlight (whole verse), Highlight words, Note, Copy and Share. **Highlight words** opens a sheet with the verse as selectable text: touch and hold a word, drag to choose the words, tap a color. The words are highlighted only in the translation they were chosen in. They are listed under Saved > Highlights with their words, and can be swiped away (Undo).

### Book and chapter picker

Status: **In review** (PR #66, #16). A bottom sheet over the reader, with a drag handle. It starts at 90% of the screen height; drag it down to close.

1. **Book list.** Heading "Old Testament" with 39 books, then heading "New Testament" with 27 books. Each row shows the book name at the left and the chapter count at the right. Tap a book to go to step 2.
2. **Chapter grid.** Header row: back button (label "All books"), book name, and the chapter count ("N chapters", or "1 chapter" for single-chapter books). Below it: a grid of tonal buttons, at least 48 × 48, at most 64 px wide, labelled 1 to N. Tap a chapter to open it at verse 1 and close the sheet.

## Daily tab

### Verse of the day (`/daily`)

Status: basic screen **Implemented** (#22, 10 single-verse references); expanded screen and the 382-passage list **In review** (PR #67, #21, #22).

Layout: app bar "Verse of the day". A centered column, max width 560 px, 16 px padding:

- **Passage text**: Noto Serif, centered, 22 × text size. A multi-verse passage is joined into one paragraph.
- **Reference label**: for example "Psalms 23:1-3 (BSB)", in title style.
- **Buttons**: tonal buttons "Copy" and "Share".
- **Read in context**: text button. Opens the reader at the first verse of the passage.
- **Continue reading Book N**: text button. Shown only when a saved reading position exists.

Rules and states:

- The verse for a date is the same for every user. The list is append-only, so a date keeps its verse. The day changes at local midnight and when the app returns to the foreground.
- Copy and Share use the passage text, a new line, and `— Reference (TRANSLATION)`. Share opens the system share sheet; on failure a snackbar says "Could not open the share sheet."
- Empty: "Today's verse is not available in this translation." Error: "Could not load the verse." + Try again. Loading: centered spinner.

### Reminder notification

Status: **In review** (PR #67, #23). This is not an in-app screen.

- At the time set in Settings, the phone shows a local notification with the verse text and reference. The app schedules the next 30 days and tops up the schedule each time it opens.
- Tap the notification to open that verse in the reader (`/verse/:book/:chapter/:verse`).

## Settings tab

### Settings (`/settings`)

Status: **In review** (PRs #66, #67, #69). In `main` it is a placeholder. A scrollable list, 16 px padding, with these sections in order:

1. **Appearance.** Segmented control: System, Light, Dark, with icons. Applies to the whole app at once.
2. **Text size.** Slider from 80% to 160% in 8 steps. The percent shows while dragging. Below it, a bordered preview box with rounded corners and the sentence "In the beginning God created the heavens and the earth." in Noto Serif at the chosen size.
3. **Translation.** Radio list of the translations in `bible.db`, grouped under a heading for each language (English, Français, Español). Each row shows the name (for example "Berean Standard Bible") with the code below it ("BSB").
4. **Language.** Radio list: "Phone language" (default), English, Français, Español. It sets the language of the app's own menus and buttons, and of the daily reminder. It does not change the Bible text; that is the Translation setting. The choice is saved as `ui_language` and applies at once.
5. **Daily verse.** Switch "Daily verse reminder" with the subtitle "A notification with the verse of the day." Below it, the row "Reminder time" (disabled while the switch is off) shows the time (default 8:00 AM) with a clock icon. Tap it to open the system time picker.
   - Turning the switch on first asks for notification permission. If the user refuses, the switch stays off and a snackbar says: "Notifications are turned off for this app. Allow them in your phone settings to get the reminder."

Section titles are headings for screen readers. Settings are saved in `shared_preferences`.

## States used on all screens

- **Loading**: centered spinner.
- **Error**: one short sentence in plain words and a "Try again" button. Details go to logs, never to the screen.
- **Empty**: one sentence that says what is missing and what to do.
- **Snackbar**: short message at the bottom, 2 seconds. Messages: "Copied", "Could not open the share sheet.", reminder denied.
- **Accessibility**: targets at least 48 dp, a label on every icon-only button, and no overflow at 200% text. See `docs/ACCESSIBILITY.md` (PR #68).

## Planned screens

Status: **Planned** (MVP 2 and later). The text below is a **proposal for review**. It settles the open layout questions so UI work and the HTML prototype can start.

### Navigation (MVP 2)

Four bottom tabs: **Read**, **Daily**, **Saved**, **Settings**. Issue #35 describes a Saved tab. Search is not a bottom tab: a search icon at the top of the Read tab opens the Search screen.

### Search screen (`/search`) - #34

- Opened from the search icon at the top of the Read tab. App bar "Search" with a back arrow. Below it, a search field at the top of the screen, with a clear (X) button.
- Filter row: scope All, Old Testament, New Testament, or one book; and the translation in use.
- Result row: the reference in bold (for example "John 3:16") and a snippet of the verse with the matched words emphasized. Tap a result to open the verse in the reader.
- Typing a reference (for example "John 3:16") shows a "Go to John 3:16" row at the top. It opens the chapter with the verse highlighted.
- States: start (hint "Search for a word or phrase"), loading, no results ("No verses found for ..."), error + Try again. Search starts after a short pause in typing.

### Saved tab (`/saved`) - #35, #36, #37, #72

- App bar "Saved" with three tabs: **Bookmarks**, **Highlights**, **Notes**.
- Bookmark row: reference, verse snippet, and the label if one is set. Sort by canon order or by date added. Swipe left to delete; a snackbar offers "Undo". Tap a row to open the verse.
- Highlight row: a color strip, reference and verse snippet. Swipe left to delete with Undo. Tap a row to open the verse.
- Notes tab: search field at the top (search in note text). Row: reference, note snippet and verse snippet. Tap a row to open the verse and the note.
- Each tab has an empty state, for example "No bookmarks yet. Select a verse and tap Bookmark."

### Verse actions (reader) - #17, #35-#39

When a verse is selected, the reader's bottom bar shows: **Bookmark** (toggle), **Highlight** (opens a row of 4 colors; tap a color to apply it, tap the same color again to remove it), **Note** (opens the note sheet), **Copy**, **Share** (opens a share sheet), and close (X).

- Highlight colors must work in light and dark themes and meet the contrast rules. A highlight shows as a background on the verse; a bookmark shows a small bookmark icon; a note shows a small note icon.
- Note sheet: reference at the top, a multiline text field, autosave, and a "Delete note" button when a note exists.
- Share sheet: "Share as text" (system share sheet) and "Share as image" (#39: preview of a verse card, style and size choice square or story, then the system share sheet).
- Partial-verse highlight (#72) is a later extension. It needs a design note before UI work.

### Phase 3 - Hebrew study (#41-#46, #73)

- **Hebrew reading mode** (#43). `WLC` appears as a translation. When it is active, the reader lays out right to left: verse text and numbers align right, and the previous/next buttons mirror. The app bar, picker, text size and themes stay the same.
- **Parallel view** (#44). A "Parallel view" item in the reader app bar menu. The chapter shows Hebrew and the paired English translation verse by verse. On phones the two texts stack per verse; on tablets they sit side by side and scroll together. The user picks the paired translation.
- **Word-by-word study sheet** (#45). Tap a Hebrew word to open a bottom sheet with the word as written, transliteration, lemma, short gloss and Strong's number. Buttons: "Open lexicon" and "Other occurrences".
- **Lexicon screen** (`/lexicon/:strongs`) (#46). App bar with the Strong's number (for example "H430"), the definition, and a list of the verses where it occurs. Tap a verse to open it.

### Phase 4 - accounts, plans, languages (#50, #53, #54)

- **Account** (`/account`). A row "Account" in Settings opens this screen. Signed out: one sentence ("Sign in to keep bookmarks, highlights and notes on all your devices. The app works without an account.") and buttons "Sign in with Apple", "Sign in with Google", and an email field with "Send sign-in link". Signed in: email address, "Sync now", "Sign out", "Export my data" and "Delete account". The app stays fully usable while signed out.
- **Reading plans** (`/plans`). Opened from a "Reading plans" card on the Daily tab. The list has starter plans (Bible in a year, Gospels in 30 days, Psalms and Proverbs). Plan detail: progress bar, today's reading rows, and the full plan list. Tap a reading to open the chapter. Plans resume after missed days; no streak or guilt mechanics.
- **French** (#53). No new screen. Louis Segond 1910 (LSG) appears in the translation menu and the Settings radio list, like OEB and KJV.
- **Web** (#55). A separate lightweight site, not an app screen.
