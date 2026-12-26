# Hebrew sources and licences

Decision for issue #41, checked 2026-12-26 by reading each project's own licence files. Nothing from this page is bundled in the app yet.

## What the study screens need

| Need | Used for |
|---|---|
| Hebrew Old Testament text with vowel points and accents | Hebrew reading mode (#43), parallel view (#44) |
| Each word with its root (lemma), Strong's number and grammar | Word-by-word sheet (#45), Strong's search (#46) |
| A Strong's dictionary (meaning of each number) | Word sheet and lexicon (#45, #46) |
| A map between Hebrew and English verse numbers | Parallel view (#44) |

## Chosen sources

| Source | What it gives | Licence | Attribution |
|---|---|---|---|
| **Open Scriptures Hebrew Bible (OSHB)**, `github.com/openscriptures/morphhb`, folder `wlc` | The Westminster Leningrad Codex text, every one of its 306,785 words tagged with lemma (Strong's number) and grammar code, in 39 book files | Text: public domain. Lemma and grammar tags: **CC BY 4.0** | Required: "Original work of the Open Scriptures Hebrew Bible available at https://github.com/openscriptures/morphhb" |
| **OSHB `VerseMap.xml`** (same repository) | Maps Hebrew (WLC) verse numbers to English (KJV) ones, about 2,000 entries, "full" or "partial" | CC BY 4.0 (same project) | Same line as above |
| **Strong's Hebrew dictionary** (1894), `github.com/openscriptures/strongs`, folder `hebrew` | 8,674 entries: Hebrew word, transliteration, pronunciation, derivation, short definition, KJV renderings | The 1894 text is public domain; the XML file says `<rights>Public Domain</rights>` | Not required; we credit Strong and Open Scriptures anyway |

Why these:

- They are the same project, so the words, Strong's numbers and verse map fit each other.
- The Hebrew text is the WLC, public domain, with vowels and accents.
- Every word has a lemma and a grammar code, so no matching step is needed.

## Things to know

1. **The scrollmapper copy of the WLC is not used for this.** It is the same text, but it has no word tags, and its books are in a different order from the canonical order the app uses. OSHB's own files are the source.
2. **Strong's JSON versus XML.** Open Scriptures also publishes a JSON/JS version of the dictionary and labels it CC BY-SA. The underlying 1894 text is public domain, and the XML says so. Plan: build the lexicon from the XML and use only Strong's own fields (word, transliteration, pronunciation, derivation, definition, KJV renderings). The XML file also holds extra definitions from other works (one rights line names the Moody Bible Institute), so those fields are **not** used. If you prefer zero ambiguity, the alternative is to accept CC BY-SA for the lexicon data only; say if you want that instead.
3. **Verse numbers differ** between the Hebrew and English Bibles in about 2,000 verses (Psalm titles counted as verse 1, Joel 2 and 3, Malachi 3 and 4, and many more). The parallel view must use the verse map, not matching numbers.
4. **Normalisation.** OSHB asks users not to apply NFC normalisation to the Hebrew, because it reorders vowel and accent marks. `docs/DATA_MODEL.md` said NFC; it now says to keep the text exactly as published.
5. **Glosses.** OSHB has no per-word English meaning. For each word the app shows the Strong's definition and KJV renderings of its root. A custom gloss would be new work (and new licence questions).

## Not chosen

| Source | Why not |
|---|---|
| Miqra al pi ha-Mesorah (MapM) | Good text, but CC BY-SA 4.0 (share-alike) and no word tags. Possible later |
| Samaritan Pentateuch | Copyrighted, free for non-commercial use only |
| Modern Hebrew Bible (scrollmapper `HebModern`) | No licence stated |
| Sefaria texts | Licences differ text by text, many non-commercial; each would need its own check |
| Hebrew New Testament (Delitzsch), issue #73 | Not in these sources; separate check |

## Attribution wording for the About screen (when Hebrew ships)

> Hebrew text: Westminster Leningrad Codex (public domain). Word analysis and verse map: Original work of the Open Scriptures Hebrew Bible available at https://github.com/openscriptures/morphhb (CC BY 4.0). Dictionary: James Strong, A Concise Dictionary of the Words in the Hebrew Bible (1894, public domain), digitised by Open Scriptures.

## The data pipeline (#42)

`tools/build_hebrew_db.py` builds a separate `hebrew.db` from the three source files, and `tools/verify_hebrew_db.py` checks it. Re-running replaces the output, so the result is the same every time. The Python tests (`python3 -m unittest discover tools/tests`) run in CI.

```
git clone --depth 1 https://github.com/openscriptures/morphhb
git clone --depth 1 https://github.com/openscriptures/strongs
python3 tools/build_hebrew_db.py morphhb/wlc strongs/hebrew/StrongHebrewG.xml morphhb/wlc/VerseMap.xml hebrew.db
python3 tools/verify_hebrew_db.py hebrew.db
```

What it does:

1. Reads each OSHB book file and writes the `words` table. The `/` marks inside a word (prefixes such as "and", "the", "in") are taken out of the shown text; the punctuation after a word (maqqef, paseq, end of verse) is kept in `trail`. Alternative Ketiv/Qere readings are left out.
2. Reads `StrongHebrewG.xml` and writes the `lexicon` table with Strong's own fields only.
3. Reads `VerseMap.xml` into `verse_map` for the parallel view.
4. Records the credits in a `meta` table, so the About screen can read them from the data.

Measured on 2026-12-26:

| | |
|---|---|
| Hebrew verses, books | 23,213 verses, 39 books |
| Words | 305,507 (alternative Ketiv/Qere readings are not counted) |
| Lexicon entries | 8,674 (every Strong's number a word uses is in it) |
| Verse map entries | 1,978 |
| File size | 22 MB, about 7 MB compressed |
| Words with no Strong's number | 5,951: standalone prefixes such as "to" and "in" |

**Separate file, bundled from the word sheet (#45).** `bible.db` is already 66 MB, so the word data stays its own `hebrew.db` (`assets/db/hebrew.db`, with its version in `hebrew_version.txt`). The app copies it to its cache folder the first time a Hebrew word is looked up, the same way as `bible.db`, so nothing is opened or copied for people who never use it. Decision: bundle it, rather than download it on first use, so the word study works offline from the first launch.

**Checked against another copy of the text.** The WLC text in scrollmapper's `WLC.json` is an independent copy. After ignoring spacing, accents and invisible joiner characters, 21,850 of the 23,213 verses (94%) agree with this database letter for letter and vowel for vowel. The rest differ in single marks (a dagesh or shin dot) or in how a Ketiv/Qere alternative is written. Those are differences between editions of the same text, not damage from the conversion.

**Not NFC.** The issue text asked for NFC normalisation. OSHB's authors warn against it because it reorders vowel and accent marks, so the Hebrew is stored exactly as published, and the verify script fails if it ever looks normalised.

**Per-word transliteration.** The sources give a transliteration for each Strong's entry (the root), not for each word form as it appears in a verse. The word sheet shows the root's transliteration. A transliteration of each inflected form would have to be generated, and is not part of this step.

## Hebrew reading text in the app (#43)

The reading text is added to `bible.db` as the translation `WLC` so the reader, the translation menu, notes, highlights and bookmarks work on it like on any other text. `tools/hebrew_verses_csv.py` writes the verse text from `hebrew.db`, then `tools/build_bible_db.py hebrew_verses.csv assets/db/bible.db WLC` adds it.

- 23,213 verses, Old Testament only (the New Testament has no Hebrew). `bible.db` grew from 58 MB to 66 MB (about 26 MB compressed in the app download).
- The word-by-word data (`words`, `lexicon`, `verse_map`) is still the separate 22 MB `hebrew.db`, not shipped, until the word sheet (#45) needs it.
- Chapters follow the Hebrew numbering: Joel has 4 chapters and Malachi 3 (English: 3 and 4). Verse numbers differ from English in about 2,000 verses, so the verse of the day, its reminder and search use another text while Hebrew is selected; the parallel view (#44) uses the verse map.
- Font: Noto Serif Hebrew (SIL Open Font License, `assets/fonts/OFL-NotoSerifHebrew.txt`). Every one of the 79 characters in the text is in the font (checked).
- Book names are shown in Hebrew while Hebrew is selected.

## Hebrew with a translation beside it (#44)

While Hebrew is selected, a menu in the reader's top bar ("Read with Hebrew") chooses a second text shown with each verse, BSB by default, or "Hebrew only". On a phone the translation is under the Hebrew verse. On a screen 720 wide or more the two sit side by side, Hebrew on the right. Each verse is its own row, so the two always stay level and there is no scroll syncing to get wrong. Swiping or picking another chapter loads both together.

The verses are matched with `assets/data/verse_map.csv` (1,977 rows, 26 KB), made from `hebrew.db` by `tools/export_verse_map.py`. A Hebrew verse with no row has the same number in English. A Hebrew verse that is part of a longer English verse shows that English verse.

## Word study (#45)

With a Hebrew verse selected, the action bar has a "Words" button. It opens a sheet with the verse's words as chips (right to left). Tapping a word shows: the word in large Hebrew type, Strong's transliteration and pronunciation, Strong's number and dictionary form, its meaning, its grammar in plain English (from the OSHB code, for example "verb, Qal, perfect, third person, masculine, singular"; prefixes such as "and" or "the" are listed as parts), where it comes from, how the King James Version translates it, and how many times it occurs, with chips for the first 30 verses (tap one to open it). A bare prefix with no Strong's number shows its grammar only.

The words are chips in a sheet rather than tappable text in the verse, so that tapping a verse still selects it for notes and highlights. The grammar text is in English in every app language; the labels are translated.

## Credits in the app

Settings > About > "Credits and licences" lists every text, the Hebrew data and the fonts with their licences, including the CC BY 4.0 credit for the Open Scriptures Hebrew Bible, and opens the licences of the open-source packages. The list is in `lib/features/settings/credits_screen.dart`; update it when a text or font is added.

## Dictionary and Strong's search (#46)

Search accepts a Strong's number (`H430`, the H is required) or Hebrew letters, with or without vowel points, and lists the matching dictionary entries instead of verses. A typed word matches an entry whose dictionary form is that word, or whose root is used in the text spelled that way (so a word with a prefix, like "the earth", finds `H776`). An entry opens a screen with the definition and a list of every verse where the number occurs (H430 has over two thousand), each with its Hebrew text, built as you scroll; tapping one opens it in the reader. The word sheet links to the same screen. Matching uses a letters-only column (`plain`, `lemma_plain`) in `hebrew.db`, made by `plain_hebrew` in `tools/build_hebrew_db.py` and `plainHebrew` in `lib/core/data/hebrew_text.dart`, which must give the same result (both are tested on the same examples). `hebrew.db` content version 2, 25 MB.
