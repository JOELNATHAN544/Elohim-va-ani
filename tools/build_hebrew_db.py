#!/usr/bin/env python3
"""Build the Hebrew study database (hebrew.db) from public sources.

Usage:
    python3 tools/build_hebrew_db.py OSHB_WLC_DIR STRONGS_XML VERSE_MAP_XML OUT.db

  OSHB_WLC_DIR  the `wlc` folder of github.com/openscriptures/morphhb
                (Gen.xml, Exod.xml, ... one OSIS file per book)
  STRONGS_XML   hebrew/StrongHebrewG.xml of github.com/openscriptures/strongs
  VERSE_MAP_XML wlc/VerseMap.xml of morphhb (Hebrew to English verse numbers)

Sources and licences: docs/HEBREW_SOURCES.md. The Hebrew text is public domain;
the word tags and verse map are CC BY 4.0 (Open Scriptures Hebrew Bible); Strong's
1894 is public domain. Only Strong's own fields are copied into the lexicon.

The Hebrew is stored exactly as published. Do NOT normalise it (NFC reorders
vowel and accent marks, and OSHB warns against it).

Tables (docs/DATA_MODEL.md):
  words(book, chapter, verse, position, surface, trail, lemma, strongs, morph)
  lexicon(strongs, lemma, xlit, pron, language, derivation, definition, kjv)
  verse_map(wlc_*, kjv_*, type)
  meta(key, value)
"""
import os
import re
import sqlite3
import sys
import xml.etree.ElementTree as ET

OSIS = "{http://www.bibletechnologies.net/2003/OSIS/namespace}"

# OSIS book id, in the app's canonical order (1 = Genesis ... 39 = Malachi).
# Bump when the content changes: the app re-installs its copy when this is higher
# (it is the SQLite user_version, same scheme as bible.db).
CONTENT_VERSION = 2

_FINAL_FORMS = str.maketrans("\u05da\u05dd\u05df\u05e3\u05e5", "\u05db\u05de\u05e0\u05e4\u05e6")
_MARKS = re.compile("[\u0591-\u05c7\u034f/]")


def plain_hebrew(text: str) -> str:
    """Letters only: no vowel points, accents or joiners, final forms made
    ordinary. What the app matches a typed Hebrew word against; the Dart version
    (lib/core/data/hebrew_text.dart) must give the same result."""
    return _MARKS.sub("", text).translate(_FINAL_FORMS)


BOOKS = (
    "Gen Exod Lev Num Deut Josh Judg Ruth 1Sam 2Sam 1Kgs 2Kgs 1Chr 2Chr Ezra Neh "
    "Esth Job Ps Prov Eccl Song Isa Jer Lam Ezek Dan Hos Joel Amos Obad Jonah Mic "
    "Nah Hab Zeph Hag Zech Mal"
).split()
BOOK_NUMBER = {name: i + 1 for i, name in enumerate(BOOKS)}


def strongs_of(lemma: str) -> str | None:
    """`c/d/776` -> `H776`; `1254 a` -> `H1254`; the last part is the word itself,
    the parts before it are prefixes such as "and" or "the"."""
    main = lemma.split("/")[-1].strip()
    m = re.match(r"(\d+)", main)
    return f"H{int(m.group(1))}" if m else None


def parse_book(path: str, book: int):
    """Words of one OSHB book file: (book, chapter, verse, position, surface,
    trail, lemma, strongs, morph). `surface` has the prefix marks (`/`) taken
    out. `trail` is the punctuation after the word (maqqef, paseq, sof pasuq)."""
    root = ET.parse(path).getroot()
    rows = []
    for verse in root.iter(OSIS + "verse"):
        osis = verse.get("osisID", "")
        m = re.fullmatch(r"[0-9A-Za-z]+\.(\d+)\.(\d+)", osis)
        if not m:
            continue  # alternative readings carry other ids
        chapter, number = int(m.group(1)), int(m.group(2))
        words: list[list] = []
        # Only words directly in the verse: variant readings (ketiv/qere
        # alternatives) sit inside <note> elements and are left out.
        for child in verse:
            if child.tag == OSIS + "w":
                lemma = child.get("lemma", "")
                words.append(
                    [
                        (child.text or "").replace("/", ""),
                        "",
                        lemma,
                        strongs_of(lemma),
                        child.get("morph", ""),
                    ]
                )
            elif child.tag == OSIS + "seg" and words:
                words[-1][1] += child.text or ""
        for position, (surface, trail, lemma, strongs, morph) in enumerate(words, 1):
            rows.append((book, chapter, number, position, surface, trail, lemma, strongs, morph))
    return rows


def _flatten(el: ET.Element) -> str:
    """Text of a Strong's note. A cross reference `<w src="433" lemma="X"/>`
    becomes `H433 (X)`."""
    out = [el.text or ""]
    for child in el:
        if child.tag == OSIS + "w" and child.get("src"):
            out.append(f"H{int(child.get('src'))} ({child.get('lemma', '')})")
        else:
            out.append(_flatten(child))
        out.append(child.tail or "")
    return re.sub(r"\s+", " ", "".join(out)).strip()


def parse_lexicon(path: str):
    """Strong's entries: (strongs, lemma, xlit, pron, language, derivation,
    definition, kjv). The numbered sense lists in the file come from other
    works and are not copied."""
    root = ET.parse(path).getroot()
    rows = []
    for div in root.iter(OSIS + "div"):
        if div.get("type") != "entry":
            continue
        head = div.find(OSIS + "w")
        if head is None or not head.get("ID"):
            continue
        notes = {n.get("type"): _flatten(n) for n in div.findall(OSIS + "note")}
        rows.append(
            (
                head.get("ID"),
                head.get("lemma", ""),
                head.get("xlit", ""),
                head.get("POS", ""),
                head.get("{http://www.w3.org/XML/1998/namespace}lang", "heb"),
                notes.get("exegesis", ""),
                notes.get("explanation", ""),
                notes.get("translation", ""),
            )
        )
    return rows


def _split_ref(ref: str):
    """`1Kgs.18.34!a` -> (book number, 18, 34, 'a')."""
    m = re.fullmatch(r"([0-9A-Za-z]+)\.(\d+)\.(\d+)(?:!([a-z]))?", ref)
    if not m or m.group(1) not in BOOK_NUMBER:
        raise ValueError(f"Unknown verse reference: {ref}")
    return BOOK_NUMBER[m.group(1)], int(m.group(2)), int(m.group(3)), m.group(4) or ""


def parse_verse_map(path: str):
    """(wlc book, chapter, verse, part, kjv book, chapter, verse, part, type)."""
    rows = []
    for v in ET.parse(path).getroot().iter():
        if v.tag.endswith("verse") and v.get("wlc"):
            rows.append((*_split_ref(v.get("wlc")), *_split_ref(v.get("kjv")), v.get("type", "full")))
    return rows


def build(wlc_dir: str, strongs_xml: str, verse_map_xml: str, out: str) -> dict:
    if os.path.exists(out):
        os.remove(out)
    con = sqlite3.connect(out)
    con.executescript(
        """
        CREATE TABLE words (
          book INTEGER NOT NULL, chapter INTEGER NOT NULL, verse INTEGER NOT NULL,
          position INTEGER NOT NULL,
          surface TEXT NOT NULL, trail TEXT NOT NULL,
          lemma TEXT NOT NULL, strongs TEXT, morph TEXT NOT NULL, plain TEXT NOT NULL,
          PRIMARY KEY (book, chapter, verse, position)
        ) WITHOUT ROWID;
        CREATE INDEX words_strongs ON words (strongs);
        CREATE TABLE lexicon (
          strongs TEXT PRIMARY KEY,
          lemma TEXT NOT NULL, xlit TEXT NOT NULL, pron TEXT NOT NULL,
          language TEXT NOT NULL,
          derivation TEXT NOT NULL, definition TEXT NOT NULL, kjv TEXT NOT NULL,
          lemma_plain TEXT NOT NULL
        ) WITHOUT ROWID;
        CREATE TABLE verse_map (
          wlc_book INTEGER NOT NULL, wlc_chapter INTEGER NOT NULL,
          wlc_verse INTEGER NOT NULL, wlc_part TEXT NOT NULL,
          kjv_book INTEGER NOT NULL, kjv_chapter INTEGER NOT NULL,
          kjv_verse INTEGER NOT NULL, kjv_part TEXT NOT NULL,
          type TEXT NOT NULL
        );
        CREATE INDEX verse_map_wlc ON verse_map (wlc_book, wlc_chapter, wlc_verse);
        CREATE INDEX verse_map_kjv ON verse_map (kjv_book, kjv_chapter, kjv_verse);
        CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL) WITHOUT ROWID;
        """
    )
    words = 0
    for name, number in BOOK_NUMBER.items():
        rows = parse_book(os.path.join(wlc_dir, f"{name}.xml"), number)
        con.executemany(
            "INSERT INTO words VALUES (?,?,?,?,?,?,?,?,?,?)",
            [r + (plain_hebrew(r[4]),) for r in rows],
        )
        words += len(rows)
    lex = parse_lexicon(strongs_xml)
    con.executemany(
        "INSERT INTO lexicon VALUES (?,?,?,?,?,?,?,?,?)",
        [r + (plain_hebrew(r[1]),) for r in lex],
    )
    vmap = parse_verse_map(verse_map_xml)
    con.executemany("INSERT INTO verse_map VALUES (?,?,?,?,?,?,?,?,?)", vmap)
    meta = {
        "hebrew_text": "Westminster Leningrad Codex (public domain), via the Open Scriptures Hebrew Bible",
        "word_tags": "Open Scriptures Hebrew Bible, CC BY 4.0: https://github.com/openscriptures/morphhb",
        "lexicon": "James Strong, A Concise Dictionary of the Words in the Hebrew Bible (1894, public domain), digitised by Open Scriptures",
        "words": str(words),
        "lexicon_entries": str(len(lex)),
        "verse_map_entries": str(len(vmap)),
    }
    con.executemany("INSERT INTO meta VALUES (?,?)", meta.items())
    con.execute(f"PRAGMA user_version = {CONTENT_VERSION}")
    con.commit()
    con.execute("VACUUM")
    con.close()
    return meta


def main() -> None:
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    meta = build(*sys.argv[1:5])
    # The app reads this small file to learn the version without opening the database.
    with open(os.path.join(os.path.dirname(os.path.abspath(sys.argv[4])), "hebrew_version.txt"), "w") as f:
        f.write(f"{CONTENT_VERSION}\n")
    print(f"Wrote {meta['words']} words, {meta['lexicon_entries']} lexicon entries, "
          f"{meta['verse_map_entries']} verse map entries to {sys.argv[4]}")


if __name__ == "__main__":
    main()
