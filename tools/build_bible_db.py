#!/usr/bin/env python3
"""Build the bundled Bible SQLite database from a CSV file.

Usage:
    python3 tools/build_bible_db.py data/web.csv assets/db/bible.db [TRANSLATION]

CSV columns (with header row): book,chapter,verse,text
  book    integer 1..66 in canonical order (1 = Genesis, 66 = Revelation)
  chapter integer
  verse   integer
  text    verse text

TRANSLATION defaults to WEB. Run the script again with another CSV and code
(for example KJV) to add more translations to the same database file.
Only use public-domain texts (WEB, KJV, Louis Segond 1910, ...).
"""
import csv
import sqlite3
import sys


def main() -> None:
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    csv_path, db_path = sys.argv[1], sys.argv[2]
    translation = sys.argv[3] if len(sys.argv) > 3 else "WEB"

    con = sqlite3.connect(db_path)
    con.execute(
        """CREATE TABLE IF NOT EXISTS verses (
             translation TEXT NOT NULL,
             book        INTEGER NOT NULL,
             chapter     INTEGER NOT NULL,
             verse       INTEGER NOT NULL,
             text        TEXT NOT NULL,
             PRIMARY KEY (translation, book, chapter, verse)
           )"""
    )
    with open(csv_path, newline="", encoding="utf-8") as f:
        rows = [
            (translation, int(r["book"]), int(r["chapter"]), int(r["verse"]), r["text"].strip())
            for r in csv.DictReader(f)
        ]
    con.executemany("INSERT OR REPLACE INTO verses VALUES (?,?,?,?,?)", rows)
    con.commit()
    con.execute("VACUUM")
    con.close()
    print(f"Wrote {len(rows)} verses ({translation}) to {db_path}")


if __name__ == "__main__":
    main()
