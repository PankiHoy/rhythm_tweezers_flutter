"""Synthesizes the sitar navigation phrases for the menus.

A Karplus-Strong string with a "jawari" bridge: the string's effective length
shortens slightly while its displacement is large, which gives the sitar its
buzz. Notes may glide (meend) into their target. A soft sympathetic drone on
Sa rings under each phrase. Pitches follow the menu music (Sa = C, Khamaj-like:
C F G Bb), so the phrases sit in key with it.

Usage: python3 tool/sfx/synth_sitar.py <out_dir>    (needs numpy)
Writes 48 kHz mono WAV: confirm.wav (rising, for Play), back.wav (falling,
for the Back button), level_start.wav (a run and slide as a level is
chosen), resume.wav (a quick pick-up), and exit_to_levels.wav (a walk down
to the low Sa).
"""

import sys
import wave
from pathlib import Path

import numpy as np

RATE = 48000
RNG = np.random.default_rng(9)

C4, F4, G4, BB4, C5, F5 = 261.63, 349.23, 392.0, 466.16, 523.25, 698.46


def string(pitch: np.ndarray, decay: float = 0.996, jawari: float = 0.012) -> np.ndarray:
    """Plucked string following a per-sample pitch curve (Hz)."""
    n = pitch.size
    # The two-point averaging filter adds half a sample of delay; compensate.
    period = RATE / pitch - 0.5
    size = int(period.max()) + 4
    buffer = np.zeros(size)
    # Mizrab pluck: a bright, short noise burst shaped like a triangle.
    burst = int(period[0])
    excitation = RNG.uniform(-1, 1, burst) * np.linspace(1, 0.3, burst)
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


def note(start_hz: float, end_hz: float, length_s: float, glide_s: float = 0.0) -> np.ndarray:
    count = int(length_s * RATE)
    pitch = np.full(count, end_hz)
    if glide_s > 0 and start_hz != end_hz:
        glide = int(glide_s * RATE)
        curve = np.linspace(0, 1, glide) ** 0.6
        pitch[:glide] = start_hz * (end_hz / start_hz) ** curve
    tone = string(pitch)
    # A little top-end sparkle from the pluck position.
    tone = tone + 0.35 * np.diff(tone, prepend=0.0)
    return tone / max(np.abs(tone).max(), 1e-9)


def sympathetic(freq: float, length_s: float) -> np.ndarray:
    t = np.arange(int(length_s * RATE)) / RATE
    ring = sum(np.sin(2 * np.pi * freq * k * t) / k for k in (1, 2, 3))
    return ring * np.exp(-t / 0.5) * np.clip(t / 0.02, 0, 1)


def phrase(notes: list[tuple[float, float, float, float, float]], tail_s: float) -> np.ndarray:
    """notes: (offset_s, from_hz, to_hz, length_s, glide_s)."""
    total = max(offset + length for offset, _, _, length, _ in notes) + tail_s
    out = np.zeros(int(total * RATE))
    for offset, start, end, length, glide in notes:
        part = note(start, end, length, glide)
        begin = int(offset * RATE)
        out[begin : begin + part.size] += part
    out += 0.05 * sympathetic(C5, total)[: out.size]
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


def write(path: Path, signal: np.ndarray, peak_db: float) -> None:
    signal = dc_block(signal)
    signal = signal / max(np.abs(signal).max(), 1e-9) * 10 ** (peak_db / 20)
    fade = int(0.06 * RATE)
    signal[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(str(path), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((signal * 32767).astype("<i2").tobytes())


def main() -> None:
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    enter = phrase(
        [
            (0.00, C4, C4, 0.30, 0),
            (0.11, F4, F4, 0.30, 0),
            (0.22, G4, G4, 0.30, 0),
            (0.33, BB4, C5, 0.75, 0.16),  # meend up into Sa
        ],
        tail_s=0.05,
    )
    exit_ = phrase(
        [
            (0.00, C5, C5, 0.30, 0),
            (0.12, BB4, BB4, 0.30, 0),
            (0.24, G4, F4, 0.62, 0.2),  # meend down, settling on Ma
        ],
        tail_s=0.05,
    )
    # Level start: a quick run up the scale, an accent on the upper Ma, and a
    # slide home to the high Sa.
    level_start = phrase(
        [
            (0.00, C4, C4, 0.22, 0),
            (0.07, F4, F4, 0.22, 0),
            (0.14, G4, G4, 0.22, 0),
            (0.21, BB4, BB4, 0.22, 0),
            (0.28, C5, C5, 0.26, 0),
            (0.42, F5, F5, 0.26, 0),
            (0.56, F5, C5, 0.85, 0.15),  # meend down into the high Sa
        ],
        tail_s=0.05,
    )
    # Resume: a quick pick-up back into the song.
    resume = phrase(
        [
            (0.00, G4, G4, 0.24, 0),
            (0.10, BB4, C5, 0.55, 0.1),
        ],
        tail_s=0.05,
    )
    # Leaving for the level list: an unhurried walk down to the low Sa.
    exit_to_levels = phrase(
        [
            (0.00, C5, C5, 0.30, 0),
            (0.14, G4, G4, 0.30, 0),
            (0.28, F4, C4, 0.80, 0.24),
        ],
        tail_s=0.05,
    )
    write(out / "resume.wav", resume, -6)
    write(out / "exit_to_levels.wav", exit_to_levels, -7)
    write(out / "confirm.wav", enter, -5)
    write(out / "back.wav", exit_, -7)
    write(out / "level_start.wav", level_start, -5)
    print("sitar phrases written to", out)


if __name__ == "__main__":
    main()
