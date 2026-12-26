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

The script also builds the full-text search index (table `verses_fts`, FTS4, see
docs/DECISIONS.md decision 20). To add the index to an existing database without
re-importing any CSV, run:
    python3 tools/build_bible_db.py --index-only assets/db/bible.db

Each run bumps the database's content version (PRAGMA user_version) and writes it
to content_version.txt next to the database. Commit both files together.
"""
import csv
import os
import sqlite3
import sys


# External-content FTS4 table over `verses.text`: it stores only the index, not a
# second copy of the text. `unicode61` with remove_diacritics=1 makes accented
# letters match unaccented ones. FTS4 is compiled into every Android and iOS SQLite.
FTS_SQL = (
    'CREATE VIRTUAL TABLE verses_fts USING fts4('
    'content="verses", matchinfo=fts3, text, tokenize=unicode61 "remove_diacritics=1")'
)


def clean_text(text: str) -> str:
    """Removes typesetting leftovers some sources keep (for example USFM/LaTeX
    from the French Perret-Gentil Rilliet text: `{[}word{]}`, `\\csp{`, `c{\\oe}ur`).
    Square brackets stay: translators use them for words added for clarity."""
    text = text.replace("{\\oe}", "\u0153").replace("{\\OE}", "\u0152")
    text = text.replace("{[}", "[").replace("{]}", "]")
    text = text.replace("\\csp{", "")
    text = text.replace(" \\ ", " ")  # a lone backslash marks a line break in a psalm
    text = text.replace("{", "").replace("}", "")
    return " ".join(text.split())


def build_index(con: sqlite3.Connection) -> None:
    """(Re)build the search index so it matches the `verses` table exactly."""
    con.execute("DROP TABLE IF EXISTS verses_fts")
    con.execute(FTS_SQL)
    con.execute("INSERT INTO verses_fts(verses_fts) VALUES('rebuild')")
    con.execute("INSERT INTO verses_fts(verses_fts) VALUES('optimize')")
    verses = con.execute("SELECT COUNT(*) FROM verses").fetchone()[0]
    indexed = con.execute("SELECT COUNT(*) FROM verses_fts").fetchone()[0]
    if verses != indexed:
        sys.exit(f"Search index has {indexed} rows but verses has {verses}.")


def finish(con: sqlite3.Connection, db_path: str) -> int:
    """Index, bump the content version, write content_version.txt."""
    build_index(con)
    con.commit()
    con.execute("VACUUM")
    # Content version: bumped on every build. The app replaces an installed
    # database whose version is lower than the bundled one.
    version = con.execute("PRAGMA user_version").fetchone()[0] + 1
    con.execute(f"PRAGMA user_version = {version}")
    con.close()
    version_file = os.path.join(os.path.dirname(os.path.abspath(db_path)), "content_version.txt")
    with open(version_file, "w", encoding="utf-8") as f:
        f.write(f"{version}\n")
    print(f"Content version {version} (also written to {version_file})")
    return version


def main() -> None:
    if len(sys.argv) == 3 and sys.argv[1] == "--index-only":
        finish(sqlite3.connect(sys.argv[2]), sys.argv[2])
        return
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
            rows.append((translation, book, int(r["chapter"]), int(r["verse"]), clean_text(r["text"])))
    books = {r[1] for r in rows}
    # Most texts have all 66 books. A text may have only the Old Testament (the
    # Hebrew WLC has 39): then the books must still be numbered 1..39.
    if books != set(range(1, 67)) and books != set(range(1, 40)):
        sys.exit("Expected books 1..66 (or 1..39 for an Old Testament only text), check the CSV book column.")
    con.executemany("INSERT OR REPLACE INTO verses VALUES (?,?,?,?,?)", rows)
    finish(con, db_path)
    print(f"Wrote {len(rows)} verses ({translation}) to {db_path}")


if __name__ == "__main__":
    main()
