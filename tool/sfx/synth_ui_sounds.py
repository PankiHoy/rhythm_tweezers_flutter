"""Synthesizes the menu sound family.

Design rules (common UI-audio practice):
- one timbre and one key (C major) for the whole set, so it reads as a family;
- instant attack with no leading silence; taps 50-120 ms, cues up to ~300 ms;
- body in the 1-3 kHz band with a bright 3-6 kHz click transient, where the
  ear is most sensitive; errors sit low-mid (200-500 Hz);
- denied falls a semitone (confirm, back, and level start are sitar
  phrases, see synth_sitar.py);
- every file peak- and loudness-matched; runtime adds slight pitch/volume
  variation so repeated taps do not fatigue.

Usage: python3 tool/sfx/synth_ui_sounds.py <out_dir>   (needs numpy)
Writes 48 kHz mono WAV files (the mixer's native rate); convert to FLAC.
"""

import sys
import wave
from pathlib import Path

import numpy as np

RATE = 48000
RNG = np.random.default_rng(42)

C5, E5, G5 = 523.25, 659.25, 783.99
C6, E6, G6 = 1046.5, 1318.5, 1568.0
C7 = 2093.0


def _t(length_s: float) -> np.ndarray:
    return np.arange(int(length_s * RATE)) / RATE


def click(length_s: float = 0.003, brightness: int = 2) -> np.ndarray:
    """Short high-passed noise burst: the 'tick' that makes a tap feel crisp."""
    noise = RNG.standard_normal(int(length_s * RATE))
    for _ in range(brightness):  # repeated differencing = gentle high-pass
        noise = np.diff(noise, prepend=0.0)
    return noise * np.exp(-_t(length_s) / (length_s / 4))


def pluck(freq: float, length_s: float = 0.09, decay_s: float = 0.035) -> np.ndarray:
    """Bright plastic pluck with a tiny downward pitch blip on the attack."""
    t = _t(length_s)
    blip = 1 + 0.035 * np.exp(-t / 0.006)
    phase = 2 * np.pi * np.cumsum(freq * blip) / RATE
    partials = [(1.0, 1.0, decay_s), (2.0, 0.28, decay_s * 0.45), (4.2, 0.12, decay_s * 0.2)]
    tone = sum(gain * np.sin(phase * ratio) * np.exp(-t / decay) for ratio, gain, decay in partials)
    attack = np.clip(t / 0.0008, 0, 1)
    body = tone * attack
    tick = np.zeros_like(body)
    burst = click()
    tick[: burst.size] = burst * 0.12 / max(np.abs(burst).max(), 1e-9)
    return body + tick


def thud(freq: float, length_s: float = 0.11) -> np.ndarray:
    """Dull low-mid knock (odd harmonics, fast decay) for errors."""
    t = _t(length_s)
    tone = sum(np.sin(2 * np.pi * freq * k * t) / k**1.6 for k in (1, 3, 5))
    return tone * np.exp(-t / 0.035) * np.clip(t / 0.001, 0, 1)


def sequence(*parts: tuple[float, np.ndarray]) -> np.ndarray:
    length = max(int(offset * RATE) + part.size for offset, part in parts)
    out = np.zeros(length)
    for offset, part in parts:
        start = int(offset * RATE)
        out[start : start + part.size] += part
    return out


def write(path: Path, signal: np.ndarray, peak_db: float) -> None:
    signal = signal / max(np.abs(signal).max(), 1e-9) * 10 ** (peak_db / 20)
    fade = min(192, signal.size)
    signal[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(str(path), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((signal * 32767).astype("<i2").tobytes())


def main() -> None:
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    write(out / "tap.wav", pluck(G6, 0.08, 0.028), -7)
    write(out / "denied.wav", sequence((0, thud(330)), (0.09, thud(311, 0.14))), -6)
    write(out / "result_line.wav", pluck(C7, 0.05, 0.012), -12)
    print("UI sounds written to", out)


if __name__ == "__main__":
    main()
