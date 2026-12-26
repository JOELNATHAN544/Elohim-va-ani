"""Tests for tools/build_hebrew_db.py. Run: python3 -m unittest discover tools/tests"""
import os
import sqlite3
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import build_hebrew_db as b  # noqa: E402

NS = 'xmlns="http://www.bibletechnologies.net/2003/OSIS/namespace"'

BOOK = f"""<?xml version="1.0" encoding="UTF-8"?>
<osis {NS}><osisText><div type="book" osisID="Gen"><chapter osisID="Gen.1">
<verse osisID="Gen.1.1">
 <w lemma="b/7225" morph="HR/Ncfsa" id="a">בְּ/רֵאשִׁ֖ית</w>
 <w lemma="1254 a" morph="HVqp3ms" id="b">בָּרָ֣א</w>
 <w lemma="430" morph="HNcmpa" id="c">אֱלֹהִ֑ים</w><seg type="x-maqqef">־</seg>
 <w lemma="c/d/776" morph="HC/Td/Ncbsa" id="d">וְ/הָ/אָֽרֶץ</w><seg type="x-sof-pasuq">׃</seg>
 <note><rdg type="x-qere"><w lemma="999" morph="HX" id="e">קרי</w></rdg></note>
</verse>
<verse osisID="Gen.1.1!x"><w lemma="1" morph="HX" id="z">x</w></verse>
</chapter></div></osisText></osis>"""

LEX = f"""<?xml version="1.0" encoding="utf-8"?>
<osis {NS}><osisText><div type="x">
<div type="entry" n="430">
 <w gloss="93c" lemma="אֱלֹהִים" morph="n-m" POS="el-o-heem'" xlit="ʼĕlôhîym" ID="H430" xml:lang="heb">אלהים</w>
 <list><item>1) (plural)</item></list>
 <note type="exegesis">plural of <w lemma="אֱלוֹהַּ" POS="el-o'-ah" src="433" xlit="x"/>;</note>
 <note type="explanation"><hi>gods</hi> in the ordinary sense</note>
 <note type="translation">angels, God.</note>
</div>
<div type="entry" n="1"><w lemma="אָב" POS="awb" xlit="ʼâb" ID="H1" xml:lang="arc">אב</w></div>
</div></osisText></osis>"""

MAP = """<?xml version="1.0"?><verseMap>
<book osisID="Gen"><verse wlc="Gen.32.1" kjv="Gen.31.55" type="full"/></book>
<book osisID="1Kgs"><verse wlc="1Kgs.18.34!a" kjv="1Kgs.18.33!b" type="partial"/></book>
</verseMap>"""


def write(dir_, name, text):
    path = os.path.join(dir_, name)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    return path


class BuildHebrewDb(unittest.TestCase):
    def test_strongs_of_takes_the_word_not_the_prefix(self):
        self.assertEqual(b.strongs_of("c/d/776"), "H776")
        self.assertEqual(b.strongs_of("1254 a"), "H1254")
        self.assertEqual(b.strongs_of("430"), "H430")
        self.assertIsNone(b.strongs_of("l"))
        self.assertIsNone(b.strongs_of("c/l"))

    def test_plain_hebrew_keeps_only_the_letters(self):
        self.assertEqual(b.plain_hebrew("בְּרֵאשִׁ֖ית"), "בראשית")
        self.assertEqual(b.plain_hebrew("בְּ/רֵאשִׁ֖ית"), "בראשית")
        self.assertEqual(b.plain_hebrew("אֱלֹהִ֑ים"), "אלהימ")  # final mem made ordinary
        self.assertEqual(b.plain_hebrew("הָאָֽרֶץ"), "הארצ")
        self.assertEqual(b.plain_hebrew(""), "")

    def test_book_numbers_follow_the_apps_order(self):
        self.assertEqual(len(b.BOOKS), 39)
        self.assertEqual(b.BOOK_NUMBER["Gen"], 1)
        self.assertEqual(b.BOOK_NUMBER["Ps"], 19)
        self.assertEqual(b.BOOK_NUMBER["Mal"], 39)

    def test_words_keep_order_marks_and_trails_and_skip_variants(self):
        with tempfile.TemporaryDirectory() as d:
            rows = b.parse_book(write(d, "Gen.xml", BOOK), 1)
        self.assertEqual([r[3] for r in rows], [1, 2, 3, 4])  # alt reading and odd id skipped
        first = rows[0]
        self.assertEqual(first[:4], (1, 1, 1, 1))
        self.assertEqual(first[4], "בְּרֵאשִׁ֖ית")  # prefix mark removed, nothing else changed
        self.assertEqual((first[6], first[7], first[8]), ("b/7225", "H7225", "HR/Ncfsa"))
        self.assertEqual(rows[2][5], "־")  # maqqef after the third word
        self.assertEqual(rows[3][5], "׃")  # sof pasuq after the last

    def test_lexicon_copies_strongs_fields_and_resolves_references(self):
        with tempfile.TemporaryDirectory() as d:
            rows = b.parse_lexicon(write(d, "s.xml", LEX))
        by = {r[0]: r for r in rows}
        self.assertEqual(set(by), {"H430", "H1"})
        h430 = by["H430"]
        self.assertEqual(h430[2:5], ("ʼĕlôhîym", "el-o-heem'", "heb"))
        self.assertEqual(h430[5], "plural of H433 (אֱלוֹהַּ);")
        self.assertEqual(h430[6], "gods in the ordinary sense")
        self.assertEqual(h430[7], "angels, God.")
        self.assertNotIn("(plural)", " ".join(h430))  # the numbered sense list is not copied
        self.assertEqual(by["H1"][4], "arc")

    def test_verse_map_splits_references_and_parts(self):
        with tempfile.TemporaryDirectory() as d:
            rows = b.parse_verse_map(write(d, "m.xml", MAP))
        self.assertEqual(rows[0], (1, 32, 1, "", 1, 31, 55, "", "full"))
        self.assertEqual(rows[1], (11, 18, 34, "a", 11, 18, 33, "b", "partial"))
        with self.assertRaises(ValueError):
            b._split_ref("Nope.1.1")

    def test_build_writes_every_table(self):
        with tempfile.TemporaryDirectory() as d:
            wlc = os.path.join(d, "wlc")
            os.mkdir(wlc)
            for name in b.BOOKS:
                text = BOOK if name == "Gen" else BOOK.replace("Gen", name)
                write(wlc, f"{name}.xml", text)
            out = os.path.join(d, "h.db")
            meta = b.build(wlc, write(d, "s.xml", LEX), write(d, "m.xml", MAP), out)
            con = sqlite3.connect(out)
            self.assertEqual(con.execute("SELECT COUNT(*) FROM words").fetchone()[0], 4 * 39)
            self.assertEqual(con.execute("SELECT COUNT(*) FROM lexicon").fetchone()[0], 2)
            self.assertEqual(con.execute("SELECT COUNT(*) FROM verse_map").fetchone()[0], 2)
            self.assertEqual(meta["words"], str(4 * 39))
            self.assertEqual(
                con.execute("SELECT plain FROM words WHERE position = 3").fetchone()[0],
                "אלהימ",
            )
            self.assertEqual(
                con.execute("SELECT lemma_plain FROM lexicon WHERE strongs = 'H430'").fetchone()[0],
                "אלהימ",
            )
            con.close()


if __name__ == "__main__":
    unittest.main()
