"""Tests for tools/release_version.py. Run: python3 -m unittest discover tools/tests"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import release_version as r  # noqa: E402


class Bump(unittest.TestCase):
    def test_a_label_sets_the_size(self):
        self.assertEqual(r.bump_of_labels(["release:major"]), "major")
        self.assertEqual(r.bump_of_labels(["bug", "release:minor"]), "minor")
        self.assertEqual(r.bump_of_labels(["release:patch"]), "patch")

    def test_no_label_is_a_patch(self):
        self.assertEqual(r.bump_of_labels([]), "patch")
        self.assertEqual(r.bump_of_labels(["bug", "dependencies"]), "patch")

    def test_skip_means_no_release(self):
        self.assertIsNone(r.bump_of_labels(["release:skip"]))

    def test_a_size_beats_skip_and_the_biggest_size_wins(self):
        self.assertEqual(r.bump_of_labels(["release:skip", "release:minor"]), "minor")
        self.assertEqual(r.bump_of_labels(["release:patch", "release:major"]), "major")

    def test_several_pull_requests(self):
        self.assertEqual(r.biggest(["patch", "minor", "patch"]), "minor")
        self.assertEqual(r.biggest([None, "patch"]), "patch")
        self.assertEqual(r.biggest(["major", "minor"]), "major")
        self.assertIsNone(r.biggest([None, None]))
        self.assertIsNone(r.biggest([]))


class Versions(unittest.TestCase):
    def test_latest_tag_is_the_highest_not_the_newest_name(self):
        tags = ["v0.9.0", "v0.10.0", "v0.2.5", "test-build", "v1.0.0-rc1", "latest"]
        self.assertEqual(r.latest_version(tags), "v0.10.0")
        self.assertIsNone(r.latest_version(["test-build"]))
        self.assertIsNone(r.latest_version([]))

    def test_bumps_reset_the_smaller_numbers(self):
        self.assertEqual(r.apply_bump((1, 4, 2), "major"), (2, 0, 0))
        self.assertEqual(r.apply_bump((1, 4, 2), "minor"), (1, 5, 0))
        self.assertEqual(r.apply_bump((1, 4, 2), "patch"), (1, 4, 3))

    def test_next_version(self):
        self.assertEqual(r.next_version("v0.1.0", "minor", "0.1.0"), (0, 2, 0))
        self.assertEqual(r.next_version("v1.9.9", "patch", "0.1.0"), (1, 9, 10))

    def test_the_first_release_is_the_pubspec_version(self):
        self.assertEqual(r.next_version(None, "patch", "0.1.0"), (0, 1, 0))
        self.assertEqual(r.next_version(None, "major", "0.3.1"), (0, 3, 1))

    def test_rejects_things_that_are_not_versions(self):
        with self.assertRaises(ValueError):
            r.parse_version("1.2")
        self.assertEqual(r.parse_version("1.2.3"), (1, 2, 3))


if __name__ == "__main__":
    unittest.main()
