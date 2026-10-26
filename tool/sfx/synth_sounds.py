"""Command line for the game's synthesized sounds.

  tool/.venv/bin/python tool/sfx/synth_sounds.py list
  tool/.venv/bin/python tool/sfx/synth_sounds.py preview tap denied --out /tmp/sfx
  tool/.venv/bin/python tool/sfx/synth_sounds.py install tap denied
  tool/.venv/bin/python tool/sfx/synth_sounds.py install --all
  tool/.venv/bin/python tool/sfx/synth_sounds.py check

preview writes WAV files to listen to; install writes the FLAC files the app
loads (48 kHz mono, the mixer's native rate); check fails when an installed
file no longer matches its recipe. Set up the environment first with
tool/setup.sh. See tool/sfx/README.md.
"""

from __future__ import annotations

import argparse
import shutil
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))

from synth.catalog import FAMILIES, all_sounds  # noqa: E402
from synth.render import render  # noqa: E402
from synth.signal import RATE, write_wav  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "assets" / "sfx"


def _roles(args: argparse.Namespace) -> list[str]:
    if args.all:
        return [sound.role for sound in all_sounds()]
    if not args.roles:
        sys.exit("name the sounds, or pass --all (see: list)")
    return args.roles


def _ffmpeg() -> str:
    path = shutil.which("ffmpeg")
    if path is None:
        sys.exit("ffmpeg is required (brew install ffmpeg)")
    return path


def _to_flac(wav: Path, flac: Path) -> None:
    flac.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        [_ffmpeg(), "-v", "error", "-y", "-i", str(wav), "-sample_fmt", "s16", str(flac)],
        check=True,
    )


def _decode(flac: Path) -> np.ndarray:
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "decoded.wav"
        subprocess.run(
            [_ffmpeg(), "-v", "error", "-y", "-i", str(flac), "-ar", str(RATE),
             "-ac", "1", "-sample_fmt", "s16", str(wav)],
            check=True,
        )
        with wave.open(str(wav)) as file:
            return np.frombuffer(file.readframes(file.getnframes()), "<i2")


def _pcm(signal: np.ndarray) -> np.ndarray:
    return (np.clip(signal, -1, 1) * 32767).astype("<i2")


def cmd_list(_: argparse.Namespace) -> None:
    for family in FAMILIES:
        print(f"{family.name} (seed {family.seed})")
        for sound in family.sounds:
            print(f"  {sound.role:16} assets/sfx/{sound.asset:28} {sound.describe}")


def cmd_preview(args: argparse.Namespace) -> None:
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    for role, (_, signal) in render(_roles(args)).items():
        write_wav(out / f"{role}.wav", signal)
        print(f"{role:16} -> {out / f'{role}.wav'}")


def cmd_install(args: argparse.Namespace) -> None:
    with tempfile.TemporaryDirectory() as tmp:
        for role, (sound, signal) in render(_roles(args)).items():
            wav = Path(tmp) / f"{role}.wav"
            write_wav(wav, signal)
            _to_flac(wav, ASSETS / sound.asset)
            print(f"{role:16} -> assets/sfx/{sound.asset}")
    print("Rebuild the app to hear them.")


# Installed files may differ from a fresh render by this many 16-bit steps
# (about -84 dBFS): another platform's libm can round a sample the other way.
CHECK_TOLERANCE = 2


def _matches(path: Path, signal: np.ndarray) -> bool:
    if not path.exists():
        return False
    installed = _decode(path).astype(np.int32)
    rendered = _pcm(signal).astype(np.int32)
    return installed.size == rendered.size and (
        np.abs(installed - rendered).max(initial=0) <= CHECK_TOLERANCE
    )


def cmd_check(_: argparse.Namespace) -> None:
    stale = []
    for role, (sound, signal) in render([s.role for s in all_sounds()]).items():
        if not _matches(ASSETS / sound.asset, signal):
            stale.append(f"{role} (assets/sfx/{sound.asset})")
    if stale:
        sys.exit("out of date with the catalog: " + ", ".join(stale))
    print(f"all {len(all_sounds())} synthesized sounds match their recipes")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("list", help="every synthesized sound").set_defaults(run=cmd_list)
    for name, run, help_text in (
        ("preview", cmd_preview, "write WAV files to listen to"),
        ("install", cmd_install, "write the FLAC files the app loads"),
    ):
        command = commands.add_parser(name, help=help_text)
        command.add_argument("roles", nargs="*")
        command.add_argument("--all", action="store_true")
        if name == "preview":
            command.add_argument("--out", required=True)
        command.set_defaults(run=run)
    commands.add_parser(
        "check", help="fail if an installed file differs from its recipe"
    ).set_defaults(run=cmd_check)
    args = parser.parse_args()
    args.run(args)


if __name__ == "__main__":
    main()
