#!/usr/bin/env python3
"""Build the bundled Bible SQLite database from a CSV file.

Usage:
    python3 tools/build_bible_db.py data/web.csv assets/db/bible.db [TRANSLATION]

CSV columns (header row, case-insensitive): book,chapter,verse,text
  book    integer 1..66 in canonical order (1 = Genesis, 66 = Revelation),
          OR a book name. With names, books are numbered by order of first
          appearance, so the file must list all 66 books in canonical order
          (the scrollmapper/bible_databases CSVs do).
  chapter integer
  verse   integer
  text    verse text

TRANSLATION defaults to OEB. Run the script again with another CSV and code
(for example KJV) to add more translations to the same database file.
Only use public-domain texts (OEB, KJV, Louis Segond 1910, ...).
"""
import csv
import sqlite3
import sys


def main() -> None:
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    csv_path, db_path = sys.argv[1], sys.argv[2]
    translation = sys.argv[3] if len(sys.argv) > 3 else "OEB"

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
    rows = []
    book_ids: dict[str, int] = {}
    with open(csv_path, newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        reader.fieldnames = [n.strip().lower() for n in reader.fieldnames or []]
        for r in reader:
            raw = r["book"].strip()
            if raw.isdigit():
                book = int(raw)
            else:
                book = book_ids.setdefault(raw, len(book_ids) + 1)
            rows.append((translation, book, int(r["chapter"]), int(r["verse"]), r["text"].strip()))
    if max(r[1] for r in rows) != 66:
        sys.exit("Expected 66 books, check the CSV book column.")
    con.executemany("INSERT OR REPLACE INTO verses VALUES (?,?,?,?,?)", rows)
    con.commit()
    con.execute("VACUUM")
    con.close()
    print(f"Wrote {len(rows)} verses ({translation}) to {db_path}")


if __name__ == "__main__":
    main()
