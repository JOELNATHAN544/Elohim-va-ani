#!/usr/bin/env python3
"""Write the Hebrew verse text of a hebrew.db as the CSV tools/build_bible_db.py reads.

Usage:
    python3 tools/hebrew_verses_csv.py hebrew.db hebrew_verses.csv
    python3 tools/build_bible_db.py hebrew_verses.csv assets/db/bible.db WLC

A verse is its words joined by spaces, with the marks that follow a word (end of
verse, paseq) kept and no space after a maqqef (the hyphen-like joiner). The
paragraph markers (open and closed section signs) at the end of some verses are
left out of the reading text. The Hebrew is not normalised.
"""
import csv
import re
import sqlite3
import sys

# The marks after the last word of a verse: sof pasuq, then maybe a section sign.
SECTION_SIGN = re.compile("(?<=\u05c3)[\u05e1\u05e4]$")  # samekh, pe after sof pasuq
MAQQEF = "\u05be"


def verse_text(words: list[tuple[str, str]]) -> str:
    out = []
    for i, (surface, trail) in enumerate(words):
        trail = SECTION_SIGN.sub("", trail)
        out.append(surface + trail)
        if i < len(words) - 1 and not trail.endswith(MAQQEF):
            out.append(" ")
    return "".join(out)


def main(db_path: str, out_path: str) -> None:
    con = sqlite3.connect(f"file:{db_path}?mode=ro", uri=True)
    rows = con.execute(
        "SELECT book, chapter, verse, surface, trail FROM words "
        "ORDER BY book, chapter, verse, position"
    )
    verses: dict[tuple[int, int, int], list[tuple[str, str]]] = {}
    for book, chapter, verse, surface, trail in rows:
        verses.setdefault((book, chapter, verse), []).append((surface, trail))
    with open(out_path, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["book", "chapter", "verse", "text"])
        for (book, chapter, verse), words in verses.items():
            w.writerow([book, chapter, verse, verse_text(words)])
    print(f"Wrote {len(verses)} verses to {out_path}")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
