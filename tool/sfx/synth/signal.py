"""Sample-level helpers shared by every instrument: timing, mixing, cleanup,
and writing the final file.

Everything works on float64 mono signals at [RATE], the game mixer's native
rate, so a rendered sound is played back without resampling.
"""

from __future__ import annotations

import wave
from pathlib import Path

import numpy as np

RATE = 48000


def samples(seconds: float) -> int:
    return int(seconds * RATE)


def mix(parts: list[tuple[float, np.ndarray]], tail_s: float = 0.0) -> np.ndarray:
    """Sums parts placed at their offsets (seconds), plus a silent tail."""
    length = max(samples(offset) + part.size for offset, part in parts)
    out = np.zeros(length + samples(tail_s))
    for offset, part in parts:
        start = samples(offset)
        out[start : start + part.size] += part
    return out


def dc_block(signal: np.ndarray, pole: float = 0.995) -> np.ndarray:
    """One-pole DC blocker: removes offset without touching audible lows."""
    out = np.zeros_like(signal)
    previous_in = previous_out = 0.0
    for i, value in enumerate(signal):
        previous_out = value - previous_in + pole * previous_out
        previous_in = value
        out[i] = previous_out
    return out


def finish(signal: np.ndarray, peak_db: float, fade_s: float) -> np.ndarray:
    """DC-free, peak-normalized to [peak_db] dBFS, faded out at the end."""
    signal = dc_block(signal)
    signal = signal / max(np.abs(signal).max(), 1e-9) * 10 ** (peak_db / 20)
    fade = min(samples(fade_s), signal.size)
    if fade:
        signal[-fade:] *= np.linspace(1, 0, fade)
    return signal


def write_wav(path: Path, signal: np.ndarray) -> None:
    """16-bit mono PCM at [RATE]."""
    clipped = np.clip(signal, -1, 1)
    with wave.open(str(path), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((clipped * 32767).astype("<i2").tobytes())
