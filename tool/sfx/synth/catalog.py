"""Every synthesized sound in the game: what it is, where it goes, and how it
is made.

Sounds are grouped in families. A family renders its sounds in the listed
order from one random stream seeded with the family's seed, so every sound is
reproducible sample for sample. Never reorder or insert into a family: only
append, or start a new family, or the sounds after the change will differ
from the files in assets/.

Pitches stay in the menu music's key (Sa = C, see sitar.py) so the set reads
as one family of sounds.
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Callable

import numpy as np

from . import sitar
from .sitar import BB4, C4, C5, C6, D3, EB3, F4, F5, G4, Note, Touch

Recipe = Callable[[np.random.Generator], np.ndarray]


@dataclass(frozen=True)
class Sound:
    """[role] matches the file name and the skin's role; [asset] is the path
    under assets/sfx/."""

    role: str
    asset: str
    describe: str
    recipe: Recipe
    peak_db: float
    fade_s: float = 0.06


@dataclass(frozen=True)
class Family:
    name: str
    seed: int
    sounds: tuple[Sound, ...]


# Menu navigation: the sitar phrases for buttons and level transitions.
NAVIGATION = Family(
    name="navigation",
    seed=9,
    sounds=(
        Sound(
            role="confirm",
            asset="ui/confirm.flac",
            describe="Play: a rising run that slides up into Sa.",
            recipe=lambda rng: sitar.phrase(
                [
                    Note.at(0.00, C4, 0.30),
                    Note.at(0.11, F4, 0.30),
                    Note.at(0.22, G4, 0.30),
                    Note(0.33, BB4, C5, 0.75, glide_s=0.16),
                ],
                rng,
            ),
            peak_db=-5,
        ),
        Sound(
            role="back",
            asset="ui/back.flac",
            describe="Back: a falling phrase settling on Ma.",
            recipe=lambda rng: sitar.phrase(
                [
                    Note.at(0.00, C5, 0.30),
                    Note.at(0.12, BB4, 0.30),
                    Note(0.24, G4, F4, 0.62, glide_s=0.2),
                ],
                rng,
            ),
            peak_db=-7,
        ),
        Sound(
            role="level_start",
            asset="ui/level_start.flac",
            describe="A level is chosen: a run up, an accent on the upper Ma, "
            "and a slide home to the high Sa.",
            recipe=lambda rng: sitar.phrase(
                [
                    Note.at(0.00, C4, 0.22),
                    Note.at(0.07, F4, 0.22),
                    Note.at(0.14, G4, 0.22),
                    Note.at(0.21, BB4, 0.22),
                    Note.at(0.28, C5, 0.26),
                    Note.at(0.42, F5, 0.26),
                    Note(0.56, F5, C5, 0.85, glide_s=0.15),
                ],
                rng,
            ),
            peak_db=-5,
        ),
        Sound(
            role="resume",
            asset="ui/resume.flac",
            describe="Resume: a quick pick-up back into the song.",
            recipe=lambda rng: sitar.phrase(
                [
                    Note.at(0.00, G4, 0.24),
                    Note(0.10, BB4, C5, 0.55, glide_s=0.1),
                ],
                rng,
            ),
            peak_db=-6,
        ),
        Sound(
            role="exit_to_levels",
            asset="ui/exit_to_levels.flac",
            describe="Leaving a level: an unhurried walk down to the low Sa.",
            recipe=lambda rng: sitar.phrase(
                [
                    Note.at(0.00, C5, 0.30),
                    Note.at(0.14, G4, 0.30),
                    Note(0.28, F4, C4, 0.80, glide_s=0.24),
                ],
                rng,
            ),
            peak_db=-7,
        ),
    ),
)

# Short feedback that answers a touch: a pluck or two with a quick decay, so
# fast repeats never smear into each other.
FEEDBACK = Family(
    name="feedback",
    seed=21,
    sounds=(
        Sound(
            role="tap",
            asset="ui/tap.flac",
            describe="A choice that opens something (a level, Retry): the "
            "chikari strings raked downward, Sa'' Sa' Pa, as loud as Play.",
            recipe=lambda rng: sitar.phrase(
                [
                    Note.at(0.000, C6, 0.30),
                    Note.at(0.012, C5, 0.35),
                    Note.at(0.024, G4, 0.40),
                ],
                rng,
                tail_s=0.0,
                touch=Touch(decay=0.993, sparkle=0.45, drone=0.04),
            ),
            peak_db=-5,
            fade_s=0.08,
        ),
        Sound(
            role="denied",
            asset="ui/denied.flac",
            describe="A locked level: two palm-muted plucks falling from komal "
            "Ga to Re, the one sour step in the set.",
            recipe=lambda rng: sitar.phrase(
                [Note.at(0.00, EB3, 0.12), Note.at(0.09, D3, 0.16)],
                rng,
                tail_s=0.0,
                touch=Touch(decay=0.95, sparkle=0.0, softness=6, drone=0),
            ),
            peak_db=-6,
            fade_s=0.04,
        ),
        Sound(
            role="result_line",
            asset="ui/result_line.flac",
            describe="Each judge remark: a soft, very short chikari tick on "
            "the high Sa.",
            recipe=lambda rng: sitar.phrase(
                [Note.at(0.00, C6, 0.09)],
                rng,
                tail_s=0.0,
                touch=Touch(decay=0.975, sparkle=0.5, drone=0),
            ),
            peak_db=-12,
            fade_s=0.03,
        ),
        Sound(
            role="level_pick",
            asset="ui/level_pick.flac",
            describe="A level tile opens its modes: a rising fourth Sa to Ma "
            "that hangs unresolved, a question before the choice.",
            recipe=lambda rng: sitar.phrase(
                [Note.at(0.00, C4, 0.14), Note.at(0.09, F4, 0.40)],
                rng,
                tail_s=0.0,
                touch=Touch(decay=0.995, sparkle=0.35, drone=0.05),
            ),
            peak_db=-6,
            fade_s=0.08,
        ),
    ),
)


def _rung(index: int, hz: float) -> Sound:
    return Sound(
        role=f"step_{index + 1}",
        asset=f"ui/step_{index + 1}.flac",
        describe=f"Rung {index + 1} of the step ladder: one pluck on scale "
        f"degree {index + 1}.",
        recipe=lambda rng: sitar.phrase(
            [Note.at(0.00, hz, 0.32)],
            rng,
            tail_s=0.0,
            touch=Touch(decay=0.995, sparkle=0.35, drone=0.03),
        ),
        peak_db=-7,
        fade_s=0.08,
    )


# A rising ladder, one pluck per scale degree: a button pressed through a
# sequence (the onboarding's Next) plays the next rung each time, so fast taps
# play a run instead of one sound over and over.
STEPS = Family(
    name="steps",
    seed=33,
    sounds=tuple(_rung(index, hz) for index, hz in enumerate(sitar.SCALE)),
)

FAMILIES: tuple[Family, ...] = (NAVIGATION, FEEDBACK, STEPS)


def all_sounds() -> list[Sound]:
    return [sound for family in FAMILIES for sound in family.sounds]


def family_of(role: str) -> Family:
    for family in FAMILIES:
        if any(sound.role == role for sound in family.sounds):
            return family
    raise KeyError(f"no synthesized sound named {role!r}")
