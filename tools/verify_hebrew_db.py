#!/usr/bin/env python3
"""Check a hebrew.db made by tools/build_hebrew_db.py.

Usage:
    python3 tools/verify_hebrew_db.py hebrew.db

Checks the counts the sources are known to have, that every Strong's number a
word uses exists in the lexicon, that every verse has words, that the verse map
points at real verses, and that the Hebrew was not normalised. Exits 1 on failure.
"""
import os
import sqlite3
import sys
import unicodedata

# Counts of the OSHB / Strong's files this was built from (docs/HEBREW_SOURCES.md).
EXPECTED_VERSES = 23213
EXPECTED_BOOKS = 39
EXPECTED_LEXICON = 8674
MIN_WORDS = 300_000


def main(path: str) -> int:
    con = sqlite3.connect(f"file:{path}?mode=ro", uri=True)
    problems: list[str] = []

    def one(sql: str, *args):
        return con.execute(sql, args).fetchone()[0]

    books = one("SELECT COUNT(DISTINCT book) FROM words")
    verses = one("SELECT COUNT(*) FROM (SELECT DISTINCT book, chapter, verse FROM words)")
    words = one("SELECT COUNT(*) FROM words")
    lexicon = one("SELECT COUNT(*) FROM lexicon")
    if books != EXPECTED_BOOKS:
        problems.append(f"{books} books, expected {EXPECTED_BOOKS}")
    if verses != EXPECTED_VERSES:
        problems.append(f"{verses} verses, expected {EXPECTED_VERSES}")
    if words < MIN_WORDS:
        problems.append(f"only {words} words")
    if lexicon != EXPECTED_LEXICON:
        problems.append(f"{lexicon} lexicon entries, expected {EXPECTED_LEXICON}")

    missing = one(
        "SELECT COUNT(DISTINCT strongs) FROM words WHERE strongs IS NOT NULL "
        "AND strongs NOT IN (SELECT strongs FROM lexicon)"
    )
    if missing:
        problems.append(f"{missing} Strong's numbers used by words are not in the lexicon")

    empty = one("SELECT COUNT(*) FROM words WHERE surface = '' OR morph = '' OR lemma = ''")
    if empty:
        problems.append(f"{empty} words have an empty text, lemma or grammar code")

    no_plain = one("SELECT COUNT(*) FROM words WHERE plain = ''") + one(
        "SELECT COUNT(*) FROM lexicon WHERE lemma_plain = ''"
    )
    if no_plain:
        problems.append(f"{no_plain} rows have no plain (letters only) form")

    # Positions must be exactly 1..n: a duplicate and a missing one in the same
    # verse would cancel out in a max-versus-count check, so also count distinct.
    gaps = one(
        "SELECT COUNT(*) FROM (SELECT MIN(position) AS lo, MAX(position) AS hi, "
        "COUNT(DISTINCT position) AS d, COUNT(*) AS n "
        "FROM words GROUP BY book, chapter, verse) WHERE lo != 1 OR hi != n OR d != n"
    )
    if gaps:
        problems.append(f"{gaps} verses have gaps in their word positions")

    bad_map = one(
        "SELECT COUNT(*) FROM verse_map m WHERE NOT EXISTS (SELECT 1 FROM words w "
        "WHERE w.book = m.wlc_book AND w.chapter = m.wlc_chapter AND w.verse = m.wlc_verse)"
    )
    if bad_map:
        problems.append(f"{bad_map} verse map entries name a Hebrew verse that does not exist")

    version = one("PRAGMA user_version")
    version_file = os.path.join(os.path.dirname(os.path.abspath(path)), "hebrew_version.txt")
    if version < 1:
        problems.append("user_version is not set")
    elif os.path.exists(version_file) and int(open(version_file).read()) != version:
        problems.append(f"hebrew_version.txt does not match user_version {version}")

    # Genesis 1:1 is the known reference point.
    gen = [r[0] for r in con.execute(
        "SELECT surface FROM words WHERE book=1 AND chapter=1 AND verse=1 ORDER BY position")]
    if len(gen) != 7 or not gen[0].startswith("\u05d1"):
        problems.append(f"Genesis 1:1 looks wrong: {gen}")
    # Not normalised: OSHB keeps marks in the order it publishes them, and NFC
    # would change that for some words.
    changed = sum(
        1 for (s,) in con.execute("SELECT surface FROM words LIMIT 50000")
        if unicodedata.normalize("NFC", s) != s
    )
    if changed == 0:
        problems.append("the Hebrew looks normalised (NFC); it must be kept as published")

    for key in ("hebrew_text", "word_tags", "lexicon"):
        if not con.execute("SELECT 1 FROM meta WHERE key = ?", (key,)).fetchone():
            problems.append(f"meta is missing the '{key}' credit")

    if problems:
        print("FAIL:\n  " + "\n  ".join(problems))
        return 1
    print(
        f"OK: {books} books, {verses} verses, {words} words, {lexicon} lexicon entries, "
        f"{one('SELECT COUNT(*) FROM verse_map')} verse map entries"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]) if len(sys.argv) == 2 else print(__doc__) or 2)
