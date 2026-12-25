#!/usr/bin/env python3
"""Convert a folder of USFM files (one per book) to the CSV that
tools/build_bible_db.py reads: book,chapter,verse,text.

Usage:
    python3 tools/usfm_to_csv.py <folder with *.sfm or *.usfm> <out.csv>

Cross references (\\x ... \\x*), footnotes (\\f ... \\f*), headings, section
titles and introductions are dropped; only the verse text is kept. A verse
range such as "\\v 3-4" is stored under its first number, and the second number
is left empty-free: the text is kept once. Books are matched by their USFM id
(GEN, EXO, ...), so file names do not matter.
"""
import csv
import re
import sys
from pathlib import Path

BOOK_IDS = (
    "GEN EXO LEV NUM DEU JOS JDG RUT 1SA 2SA 1KI 2KI 1CH 2CH EZR NEH EST JOB PSA PRO "
    "ECC SNG ISA JER LAM EZK DAN HOS JOL AMO OBA JON MIC NAM HAB ZEP HAG ZEC MAL "
    "MAT MRK LUK JHN ACT ROM 1CO 2CO GAL EPH PHP COL 1TH 2TH 1TI 2TI TIT PHM HEB "
    "JAS 1PE 2PE 1JN 2JN 3JN JUD REV"
).split()

NOTE = re.compile(r"\\(x|f|fe)\s.*?\\\1\*", re.S)
MARKER = re.compile(r"\\\+?[a-z]+[0-9]?\*?")  # \wj \wj* \nd \qs ...
# Paragraph and heading markers that start a line.
SKIP_LINES = ("\\s", "\\r", "\\d", "\\ms", "\\mr", "\\sp", "\\mt", "\\imt", "\\ip",
              "\\is", "\\io", "\\iot", "\\h", "\\toc", "\\ide", "\\id", "\\rem", "\\cl", "\\cp")


def parse_book(path: Path):
    verses: dict[tuple[int, int], str] = {}
    chapter = 0
    verse = 0
    book = None
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if line.startswith("\\id "):
            book = line.split()[1].upper()
            continue
        if line.startswith("\\c "):
            chapter = int(line.split()[1])
            verse = 0
            continue
        if line.startswith(SKIP_LINES):
            continue
        m = re.match(r"\\v\s+(\d+)\S*\s*(.*)", line)
        if m:
            verse = int(m.group(1))
            text = m.group(2)
        elif chapter and verse and line.startswith("\\"):
            text = re.sub(r"^\\[a-z]+[0-9]?\s*", "", line)  # \q1 \p \pi ...
        else:
            continue
        verses[(chapter, verse)] = verses.get((chapter, verse), "") + " " + text
    return book, verses


def clean(text: str) -> str:
    text = NOTE.sub("", text)
    text = MARKER.sub("", text)
    return " ".join(text.split())


def main() -> None:
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    folder, out = Path(sys.argv[1]), Path(sys.argv[2])
    books = {}
    for p in sorted([*folder.glob("*.sfm"), *folder.glob("*.usfm")]):
        book, verses = parse_book(p)
        if book in BOOK_IDS:
            books[BOOK_IDS.index(book) + 1] = verses
    missing = [BOOK_IDS[i - 1] for i in range(1, 67) if i not in books]
    if missing:
        sys.exit(f"Missing books: {' '.join(missing)}")
    with out.open("w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["book", "chapter", "verse", "text"])
        for b in sorted(books):
            for (c, v), t in sorted(books[b].items()):
                w.writerow([b, c, v, clean(t)])
    print(f"Wrote {sum(len(v) for v in books.values())} verses to {out}")


if __name__ == "__main__":
    main()
