"""A sitar: a Karplus-Strong string with a "jawari" bridge.

The bridge shortens the string's effective length slightly while its
displacement is large, which gives the sitar its buzz. Notes may glide (meend)
into their target, and a soft sympathetic string on Sa rings under a phrase.

Every function that plucks takes the random generator explicitly, so a sound
renders the same samples every time from its family's seed (see catalog.py).
"""

from __future__ import annotations

from dataclasses import dataclass

import numpy as np

from .signal import RATE

# The menu music's key: Sa = C, Khamaj-like (C F G Bb), plus the low komal Ga
# and Re used by the error sound.
D3, EB3 = 146.83, 155.56
C4, F4, G4, BB4 = 261.63, 349.23, 392.0, 466.16
C5, F5, G5, BB5 = 523.25, 698.46, 783.99, 932.33
C6 = 1046.5

# The scale itself, low to high: the rungs of the step ladder (catalog.py).
SCALE = (C4, F4, G4, BB4, C5, F5, G5, BB5)


@dataclass(frozen=True)
class Note:
    """One pluck: [offset_s] into the phrase, gliding from [start_hz] to
    [end_hz] over [glide_s], ringing for [length_s]."""

    offset_s: float
    start_hz: float
    end_hz: float
    length_s: float
    glide_s: float = 0.0

    @staticmethod
    def at(offset_s: float, hz: float, length_s: float) -> "Note":
        return Note(offset_s, hz, hz, length_s)


@dataclass(frozen=True)
class Touch:
    """How the strings are played: [decay] below the default damps them like
    a palm-muted string, [sparkle] is the top end from the pluck position,
    [softness] smooths the pick's attack (0 is a bright mizrab, a few passes a
    dull thump), and [drone] is the level of the sympathetic Sa."""

    decay: float = 0.996
    sparkle: float = 0.35
    softness: int = 0
    drone: float = 0.05


OPEN = Touch()


def string(
    pitch: np.ndarray,
    rng: np.random.Generator,
    decay: float = 0.996,
    jawari: float = 0.012,
    softness: int = 0,
) -> np.ndarray:
    """A plucked string following a per-sample pitch curve (Hz)."""
    n = pitch.size
    # The two-point averaging filter adds half a sample of delay; compensate.
    period = RATE / pitch - 0.5
    size = int(period.max()) + 4
    buffer = np.zeros(size)
    # Mizrab pluck: a bright, short noise burst shaped like a triangle.
    burst = int(period[0])
    excitation = rng.uniform(-1, 1, burst) * np.linspace(1, 0.3, burst)
    for _ in range(softness):  # a softer touch: low-pass the pick's burst
        excitation = np.convolve(excitation, [0.25, 0.5, 0.25], mode="same")
    buffer[:burst] = excitation - excitation.mean()  # no DC in the string
    out = np.zeros(n)
    write = burst % size
    previous = 0.0
    for i in range(n):
        # The bridge shortens the string a touch when it swings wide.
        delay = period[i] * (1 - jawari * min(abs(previous) * 3, 1))
        read = (write - delay) % size
        low = int(read)
        frac = read - low
        sample = buffer[low] * (1 - frac) + buffer[(low + 1) % size] * frac
        value = decay * 0.5 * (sample + previous)
        previous = sample
        buffer[write] = value
        write = (write + 1) % size
        out[i] = value
    return out


def pluck(note: Note, rng: np.random.Generator, touch: Touch = OPEN) -> np.ndarray:
    """One note, peak-normalized."""
    count = int(note.length_s * RATE)
    pitch = np.full(count, note.end_hz)
    if note.glide_s > 0 and note.start_hz != note.end_hz:
        glide = int(note.glide_s * RATE)
        curve = np.linspace(0, 1, glide) ** 0.6
        pitch[:glide] = note.start_hz * (note.end_hz / note.start_hz) ** curve
    tone = string(pitch, rng, decay=touch.decay, softness=touch.softness)
    tone = tone + touch.sparkle * np.diff(tone, prepend=0.0)
    return tone / max(np.abs(tone).max(), 1e-9)


def sympathetic(freq: float, length_s: float) -> np.ndarray:
    t = np.arange(int(length_s * RATE)) / RATE
    ring = sum(np.sin(2 * np.pi * freq * k * t) / k for k in (1, 2, 3))
    return ring * np.exp(-t / 0.5) * np.clip(t / 0.02, 0, 1)


def phrase(
    notes: list[Note],
    rng: np.random.Generator,
    tail_s: float = 0.05,
    touch: Touch = OPEN,
) -> np.ndarray:
    """Notes played in order over the sympathetic drone."""
    total = max(note.offset_s + note.length_s for note in notes) + tail_s
    # Each note's start and length round down separately, so a note can end
    # one sample past int(total * RATE); the buffer grows to hold it.
    end = max(int(n.offset_s * RATE) + int(n.length_s * RATE) for n in notes)
    out = np.zeros(max(int(total * RATE), end))
    for note in notes:
        part = pluck(note, rng, touch)
        begin = int(note.offset_s * RATE)
        out[begin : begin + part.size] += part
    if touch.drone > 0:
        # A sample to spare, so rounding never leaves the ring short.
        out += touch.drone * sympathetic(C5, (out.size + 1) / RATE)[: out.size]
    return out
