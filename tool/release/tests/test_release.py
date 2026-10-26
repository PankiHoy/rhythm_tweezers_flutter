import datetime
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from release import (  # noqa: E402
    Release,
    ReleaseError,
    Version,
    check,
    cut_changelog,
    plan_cut,
    read_pubspec,
    releases,
    required_bump,
    unreleased_sections,
    write_pubspec,
)

PUBSPEC = "name: game\nversion: 0.2.0+4\n"

CHANGELOG = """# Changelog

## Unreleased

### Added

- Hard mode.

### Fixed

- A crash.

## 0.2.0 "Salon Opening" - 2026-10-25

### Added

- Levels.

## 0.1.0 - 2026-09-05

### Added

- Gameplay.
"""


class ProjectRepoTest(unittest.TestCase):
    def test_the_repository_follows_the_rules(self):
        root = Path(__file__).resolve().parents[3]
        pubspec = (root / "pubspec.yaml").read_text()
        changelog = (root / "CHANGELOG.md").read_text()
        self.assertEqual(check(pubspec, changelog), [])


class PubspecTest(unittest.TestCase):
    def test_reads_and_writes_the_version(self):
        self.assertEqual(read_pubspec(PUBSPEC), (Version(0, 2, 0), 4))
        written = write_pubspec(PUBSPEC, Version(0, 3, 0), 5)
        self.assertEqual(read_pubspec(written), (Version(0, 3, 0), 5))
        self.assertTrue(written.startswith("name: game\n"))

    def test_rejects_a_version_without_a_build_number(self):
        with self.assertRaises(ReleaseError):
            read_pubspec("version: 0.2.0\n")


class ChangelogTest(unittest.TestCase):
    def test_counts_unreleased_entries_per_section(self):
        self.assertEqual(unreleased_sections(CHANGELOG), {"Added": 1, "Fixed": 1})

    def test_rejects_unknown_and_misordered_sections(self):
        unknown = CHANGELOG.replace("### Fixed", "### Tweaks")
        misordered = CHANGELOG.replace("### Added\n\n- Hard", "### Removed\n\n- Hard")
        misordered = misordered.replace("### Fixed", "### Added", 1)
        for text in (unknown, misordered):
            with self.assertRaises(ReleaseError):
                unreleased_sections(text)

    def test_reads_release_history(self):
        history = releases(CHANGELOG)
        self.assertEqual([str(r.version) for r in history], ["0.2.0", "0.1.0"])
        self.assertEqual(history[0].name, "Salon Opening")
        self.assertIsNone(history[1].name)

    def test_cut_moves_unreleased_under_a_dated_heading(self):
        release = Release(Version(0, 3, 0), "Precision Cut", datetime.date(2026, 10, 26))
        text = cut_changelog(CHANGELOG, release)
        self.assertIn('## Unreleased\n\n## 0.3.0 "Precision Cut" - 2026-10-26\n\n### Added', text)
        self.assertEqual(unreleased_sections(text), {})
        self.assertEqual(releases(text)[0], release)
        self.assertEqual(check(write_pubspec(PUBSPEC, Version(0, 3, 0), 5), text), [])


class RulesTest(unittest.TestCase):
    def test_only_fixes_make_a_patch(self):
        v = Version(0, 3, 0)
        self.assertEqual(required_bump(v, {"Fixed": 2}), "patch")
        for section in ("Added", "Changed", "Removed", "Breaking"):
            self.assertEqual(required_bump(v, {section: 1, "Fixed": 1}), "minor")

    def test_breaking_needs_a_major_once_stable(self):
        self.assertEqual(required_bump(Version(1, 2, 0), {"Breaking": 1}), "major")

    def test_nothing_to_release_is_an_error(self):
        with self.assertRaises(ReleaseError):
            required_bump(Version(0, 3, 0), {})

    def test_cut_must_match_the_required_bump(self):
        v = Version(0, 2, 0)
        added = {"Added": 1}
        self.assertEqual(plan_cut(v, added, "minor", "Name"), Version(0, 3, 0))
        with self.assertRaises(ReleaseError):
            plan_cut(v, added, "patch", None)
        with self.assertRaises(ReleaseError):
            plan_cut(Version(1, 0, 0), added, "major", "Name")

    def test_first_stable_release_is_cut_on_purpose(self):
        self.assertEqual(plan_cut(Version(0, 9, 1), {"Fixed": 1}, "major", "Launch"), Version(1, 0, 0))

    def test_names_minor_releases_and_never_patches(self):
        with self.assertRaises(ReleaseError):
            plan_cut(Version(0, 2, 0), {"Added": 1}, "minor", None)
        with self.assertRaises(ReleaseError):
            plan_cut(Version(0, 2, 0), {"Fixed": 1}, "patch", "Name")


class CheckTest(unittest.TestCase):
    def test_accepts_consistent_files(self):
        self.assertEqual(check(PUBSPEC, CHANGELOG), [])

    def test_pubspec_must_match_the_latest_release(self):
        problems = check("version: 0.3.0+5\n", CHANGELOG)
        self.assertTrue(any("latest changelog release" in p for p in problems))

    def test_history_must_descend(self):
        swapped = CHANGELOG.replace('0.2.0 "Salon Opening"', "0.0.9")
        self.assertTrue(check("version: 0.0.9+4\n", swapped))

    def test_minor_releases_need_names(self):
        unnamed = CHANGELOG.replace(' "Salon Opening"', "")
        self.assertTrue(any("needs a name" in p for p in check(PUBSPEC, unnamed)))


if __name__ == "__main__":
    unittest.main()
