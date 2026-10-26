"""Tests for the sound synthesizer.

  tool/.venv/bin/python -m unittest discover -s tool/sfx/tests -v
"""

from __future__ import annotations

import shutil
import subprocess
import sys
import unittest
from dataclasses import replace
from pathlib import Path

import numpy as np

TOOL = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOL))

from synth.catalog import FAMILIES, Family, all_sounds, family_of  # noqa: E402
from synth.render import render, render_family  # noqa: E402
from synth import sitar  # noqa: E402
from synth.signal import RATE  # noqa: E402


class CatalogTest(unittest.TestCase):
    def test_roles_and_assets_are_unique(self) -> None:
        roles = [sound.role for sound in all_sounds()]
        assets = [sound.asset for sound in all_sounds()]
        self.assertEqual(len(roles), len(set(roles)))
        self.assertEqual(len(assets), len(set(assets)))
        for sound in all_sounds():
            self.assertTrue(sound.asset.endswith(f"{sound.role}.flac"), sound.role)

    def test_family_seeds_are_unique(self) -> None:
        seeds = [family.seed for family in FAMILIES]
        self.assertEqual(len(seeds), len(set(seeds)))

    def test_unknown_role_is_an_error(self) -> None:
        with self.assertRaises(KeyError):
            family_of("no_such_sound")


class RenderTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.rendered = {
            role: signal for role, (_, signal) in render([s.role for s in all_sounds()]).items()
        }

    def test_every_render_is_reproducible(self) -> None:
        again = render([s.role for s in all_sounds()])
        for role, (_, signal) in again.items():
            np.testing.assert_array_equal(signal, self.rendered[role], err_msg=role)

    def test_sounds_are_clean_and_levelled(self) -> None:
        for sound in all_sounds():
            signal = self.rendered[sound.role]
            with self.subTest(sound.role):
                self.assertTrue(np.all(np.isfinite(signal)))
                peak_db = 20 * np.log10(np.abs(signal).max())
                self.assertAlmostEqual(peak_db, sound.peak_db, places=2)
                # Starts at once: audible within the first 5 ms.
                self.assertGreater(np.abs(signal[: RATE // 200]).max(), 0.01)
                # Ends in silence, with no offset left over.
                self.assertLess(abs(signal[-1]), 1e-3)
                self.assertLess(abs(signal.mean()), 0.01)
                self.assertLess(signal.size / RATE, 2.0)

    def test_feedback_sounds_are_short(self) -> None:
        quick = (("tap", 0.45), ("result_line", 0.25), ("level_pick", 0.5))
        steps = [(s.role, 0.35) for s in family_of("step_1").sounds]
        for role, longest_s in quick + tuple(steps):
            self.assertLessEqual(self.rendered[role].size / RATE, longest_s, role)

    def test_phrases_hold_notes_whose_rounding_runs_past_the_end(self) -> None:
        # 0.012 s + 0.35 s round down to one sample past int(0.362 s * RATE).
        notes = [sitar.Note.at(0.0, sitar.C5, 0.3), sitar.Note.at(0.012, sitar.C5, 0.35)]
        out = sitar.phrase(notes, np.random.default_rng(0), tail_s=0.0)
        self.assertGreaterEqual(out.size, int(0.012 * RATE) + int(0.35 * RATE))

    def test_appending_to_a_family_keeps_its_sounds(self) -> None:
        for family in FAMILIES:
            extra = replace(family.sounds[-1], role="appended", asset="ui/appended.flac")
            longer = Family(family.name, family.seed, family.sounds + (extra,))
            before = render_family(family)
            after = render_family(longer)
            for role, signal in before.items():
                np.testing.assert_array_equal(signal, after[role], err_msg=role)


@unittest.skipUnless(shutil.which("ffmpeg"), "ffmpeg is not installed")
class InstalledAssetsTest(unittest.TestCase):
    def test_assets_match_their_recipes(self) -> None:
        result = subprocess.run(
            [sys.executable, str(TOOL / "synth_sounds.py"), "check"],
            capture_output=True,
            text=True,
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)


if __name__ == "__main__":
    unittest.main()
