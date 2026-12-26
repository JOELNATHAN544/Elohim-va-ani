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

## Plan for the data pipeline (#42)

1. A script reads OSHB `wlc/*.xml`, splits each `<w>` into its parts (the `/` marks prefixes such as "and", "the", "in"), and writes the `words` table.
2. A script reads `StrongHebrewG.xml` and writes the `lexicon` table, with the fields listed above.
3. A script reads `VerseMap.xml` into a small table for the parallel view.
4. A check script verifies counts (23,213 verses, 306,785 words), that every Strong's number used in a word exists in the lexicon, and the sizes.
