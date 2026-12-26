"""Tests for tools/hebrew_verses_csv.py. Run: python3 -m unittest discover tools/tests"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import hebrew_verses_csv as h  # noqa: E402


class VerseText(unittest.TestCase):
    def test_words_are_joined_by_spaces_and_maqqef_joins_without_one(self):
        words = [("עַל", "\u05be"), ("פְּנֵי", ""), ("הַמָּיִם", "\u05c3")]
        self.assertEqual(h.verse_text(words), "עַל\u05beפְּנֵי הַמָּיִם\u05c3")

    def test_the_paragraph_sign_after_the_end_of_verse_is_dropped(self):
        self.assertEqual(h.verse_text([("אֶרֶץ", "\u05c3\u05e4")]), "אֶרֶץ\u05c3")
        self.assertEqual(h.verse_text([("אֶרֶץ", "\u05c3\u05e1")]), "אֶרֶץ\u05c3")

    def test_a_letter_at_the_end_of_a_word_is_not_a_paragraph_sign(self):
        self.assertEqual(h.verse_text([("כֹּל", "")]), "כֹּל")


if __name__ == "__main__":
    unittest.main()
