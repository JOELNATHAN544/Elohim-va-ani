#!/usr/bin/env python3
"""Check the bundled Bible database before it is committed or released.

    python3 tools/verify_bible_db.py [assets/db/bible.db]

Checks that the content version in the file matches content_version.txt, that
the search index (verses_fts) has one row per verse, and that a few known
searches return the expected verses. Exits non-zero on the first problem.
"""
import os
import sqlite3
import sys
import time


def fail(message: str) -> None:
    sys.exit(f"FAIL: {message}")


def has_translation(con: sqlite3.Connection, code: str) -> bool:
    return con.execute("SELECT 1 FROM verses WHERE translation = ? LIMIT 1", (code,)).fetchone() is not None


def main() -> None:
    db_path = sys.argv[1] if len(sys.argv) > 1 else "assets/db/bible.db"
    con = sqlite3.connect(f"file:{db_path}?mode=ro", uri=True)

    version_file = os.path.join(os.path.dirname(os.path.abspath(db_path)), "content_version.txt")
    file_version = int(open(version_file, encoding="utf-8").read().strip())
    db_version = con.execute("PRAGMA user_version").fetchone()[0]
    if file_version != db_version:
        fail(f"content_version.txt says {file_version}, the database says {db_version}")

    verses = con.execute("SELECT COUNT(*) FROM verses").fetchone()[0]
    try:
        indexed = con.execute("SELECT COUNT(*) FROM verses_fts").fetchone()[0]
    except sqlite3.OperationalError as e:
        fail(f"search index unavailable: {e}")
    if indexed != verses:
        fail(f"search index has {indexed} rows, verses has {verses}")

    def search(query: str, translation: str = "KJV") -> list[tuple[int, int, int]]:
        rows = con.execute(
            # CROSS JOIN: same query shape as the app (see bible_repository.dart).
            "SELECT v.book, v.chapter, v.verse FROM verses_fts f CROSS JOIN verses v ON v.rowid = f.rowid "
            "WHERE verses_fts MATCH ? AND v.translation = ? ORDER BY v.book, v.chapter, v.verse",
            (query, translation),
        )
        return list(rows)

    if (19, 23, 1) not in search("shepherd"):
        fail("searching 'shepherd' did not find Psalm 23:1")
    if search('"the lord is my shepherd"') != [(19, 23, 1)]:
        fail("the phrase 'the lord is my shepherd' should match only Psalm 23:1")
    if not search("shepher*"):
        fail("prefix search found nothing")

    # The query must stay fast as translations are added. Without the forced join
    # order a common word took seconds on a desktop once there were five.
    for word in ("love", "the", "god*"):
        started = time.perf_counter()
        rows = search(word, "BSB" if has_translation(con, "BSB") else "KJV")
        elapsed = time.perf_counter() - started
        if elapsed > 0.5:
            fail(f"searching {word!r} took {elapsed * 1000:.0f} ms ({len(rows)} hits)")

    translations = [r[0] for r in con.execute("SELECT DISTINCT translation FROM verses ORDER BY 1")]
    print(f"OK: version {db_version}, {verses} verses in {len(translations)} translations ({", ".join(translations)}), index matches, sample searches pass and are fast")


if __name__ == "__main__":
    main()
