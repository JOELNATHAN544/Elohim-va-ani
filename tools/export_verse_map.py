#!/usr/bin/env python3
"""Write the verses whose numbers differ between the Hebrew and English Bibles.

Usage:
    python3 tools/export_verse_map.py hebrew.db assets/data/verse_map.csv

Each row says "Hebrew verse -> English verse" (book, Hebrew chapter, Hebrew verse,
English chapter, English verse). A Hebrew verse that has no row is numbered the
same in English. Verses that are only partly shared (the sources mark 7 of them
"partial") map to the whole English verse.
"""
import csv
import sqlite3
import sys


def main(db_path: str, out_path: str) -> None:
    con = sqlite3.connect(f"file:{db_path}?mode=ro", uri=True)
    rows = con.execute(
        "SELECT DISTINCT wlc_book, wlc_chapter, wlc_verse, kjv_chapter, kjv_verse "
        "FROM verse_map WHERE wlc_chapter != kjv_chapter OR wlc_verse != kjv_verse "
        "ORDER BY 1, 2, 3, 4, 5"
    ).fetchall()
    with open(out_path, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["book", "hebrew_chapter", "hebrew_verse", "english_chapter", "english_verse"])
        w.writerows(rows)
    print(f"Wrote {len(rows)} rows to {out_path}")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
