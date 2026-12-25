# Accessibility

The app should be usable with a screen reader, with very large text, and with a thumb on a small phone. This page says what is checked automatically and gives the manual checklist for what is not.

## Checked automatically

`test/accessibility_test.dart` runs on every push:

- Reader, daily verse, settings and "not found" at **200% text scale on a 360 x 640 phone**: no overflow.
- The chapter picker at 200%.
- Flutter's `androidTapTargetGuideline` (targets at least 48 x 48 dp) and `labeledTapTargetGuideline` (every tappable thing has a label) on reader, daily verse and settings.
- A verse is announced as one phrase ("Verse 3: In the beginning..."), chapter buttons as "Chapter 7", and settings sections are headings.

The app has no custom animations, so there is nothing to reduce for "reduce motion". Page transitions are the platform defaults.

## Rules for new screens

- Every icon-only button has a `tooltip` (it doubles as the screen reader label).
- Use `Semantics(header: true, ...)` for section headings.
- Do not show information by color alone.
- Text uses theme styles and scales with the system text size and the in-app text size. Never give text a fixed height.
- Rows that hold several buttons use `Expanded` or `Wrap`, not a bare `Row`, so they survive 200% text.
- Strings go in `lib/l10n/app_en.arb`, never in widgets.

## Manual checklist (before each release)

Do this on one real Android phone with **TalkBack** and one iPhone with **VoiceOver**, in light and dark mode, with the system text size at its largest.

| # | Check | Android | iOS |
|---|---|---|---|
| 1 | Swiping through the Read tab reads: chapter title (button), translation (button), verses in order, Previous, Next, bottom tabs | | |
| 2 | Each verse is read as "Verse N: text" and says "selected" after a double tap | | |
| 3 | Chapter title opens the picker; books are read in order; "All books" returns | | |
| 4 | Chapter buttons are read as "Chapter N" | | |
| 5 | Daily tab: verse, reference, then Copy, Share, Read in context. Copy announces "Copied" | | |
| 6 | Settings: section headings can be jumped to; the text size slider announces a percent; the reminder switch announces on or off | | |
| 7 | Turning the reminder on prompts for permission; a refusal is announced | | |
| 8 | With the largest system text size nothing is cut off or overlaps, and every control can still be reached by scrolling | | |
| 9 | Focus never gets trapped in a sheet or dialog; Back or the escape gesture closes it | | |
| 10 | A received reminder is read out in full by the screen reader | | |

Record problems as issues with the `ui` label and the device and OS version.
