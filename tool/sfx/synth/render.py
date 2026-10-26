"""Turns catalog recipes into finished signals."""

from __future__ import annotations

import numpy as np

from .catalog import Family, Sound, family_of
from .signal import finish


def render_family(family: Family) -> dict[str, np.ndarray]:
    """Every sound of [family], in order, from its one random stream."""
    rng = np.random.default_rng(family.seed)
    return {
        sound.role: finish(sound.recipe(rng), sound.peak_db, sound.fade_s)
        for sound in family.sounds
    }


def render(roles: list[str]) -> dict[str, tuple[Sound, np.ndarray]]:
    """The named sounds. A family is rendered up to its last requested sound,
    since its stream must be consumed in order."""
    out: dict[str, tuple[Sound, np.ndarray]] = {}
    for role in roles:
        if role in out:
            continue
        family = family_of(role)
        signals = render_family(family)
        for sound in family.sounds:
            if sound.role in roles:
                out[sound.role] = (sound, signals[sound.role])
    return out
