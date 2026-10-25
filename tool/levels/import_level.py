"""Imports a Rhythm Tweezers level (RHRE3 .rhre3, Heaven Studio .riq, a .zip,
or a folder) into the bundled catalog.

Usage:
  python3 tool/levels/import_level.py <file-or-folder> [--slot N] [--name NAME]

  --slot N   fill catalog position N (replaces a "coming soon" slot, or
             inserts there); without it the level is appended.
  --name     folder/id name; defaults to the archive name.

Steps: unpack, find the chart JSON and the audio (format detected by content,
not by extension), validate the chart with the game's own parser, copy both
into assets/levels/<name>/, trim leading silence from the music (shifting the
chart's music offset to match), then update assets/levels/catalog.json and
the asset list in pubspec.yaml.
"""

from __future__ import annotations

import argparse
import json
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CATALOG = ROOT / "assets" / "levels" / "catalog.json"
PUBSPEC = ROOT / "pubspec.yaml"
# Formats the native audio engine (SoLoud) decodes directly.
PLAYABLE = {"mp3": "mp3", "ogg": "ogg", "wav": "wav", "flac": "flac"}


def fail(message: str) -> None:
    print(f"✗ {message}", file=sys.stderr)
    sys.exit(1)


def unpack(source: Path, workdir: Path) -> Path:
    if source.is_dir():
        return source
    try:
        with zipfile.ZipFile(source) as archive:
            archive.extractall(workdir)
    except zipfile.BadZipFile:
        fail(f"{source.name} is not a zip-based level archive")
    return workdir


def find_chart(folder: Path) -> Path:
    candidates = [path for path in folder.rglob("*.json") if not path.name.startswith(".")]
    preferred = [path for path in candidates if path.name.lower() == "remix.json"]
    if preferred:
        return preferred[0]
    if len(candidates) == 1:
        return candidates[0]
    fail(f"could not pick a chart among: {[path.name for path in candidates]}")


def probe_format(path: Path) -> str | None:
    result = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=format_name", "-of", "csv=p=0", str(path)],
        capture_output=True,
        text=True,
    )
    if result.returncode != 0 or not result.stdout.strip():
        return None
    return result.stdout.strip().split(",")[0]


def find_audio(folder: Path, chart: Path) -> tuple[Path, str]:
    """Returns the audio file and its detected container (mp3, ogg, ...)."""
    for path in sorted(folder.rglob("*"), key=lambda p: -p.stat().st_size if p.is_file() else 0):
        if not path.is_file() or path == chart or path.suffix.lower() in {".json", ".png", ".jpg"}:
            continue
        detected = probe_format(path)
        if detected:
            return path, detected
    fail("no audio file found in the level")


def slugify(name: str) -> str:
    slug = re.sub(r"[^a-z0-9]+", "_", name.lower()).strip("_")
    return slug or "level"


def install_audio(audio: Path, detected: str, target_dir: Path) -> str:
    extension = PLAYABLE.get(detected)
    if extension:
        name = f"music.{extension}"
        shutil.copyfile(audio, target_dir / name)
    else:
        # e.g. AAC/m4a: convert losslessly-enough to FLAC for the engine.
        name = "music.flac"
        subprocess.run(
            ["ffmpeg", "-v", "error", "-y", "-i", str(audio), str(target_dir / name)],
            check=True,
        )
    return name


def leading_silence(path: Path) -> float:
    """Seconds of silence (below -50 dB) at the very start of the file."""
    result = subprocess.run(
        ["ffmpeg", "-i", str(path), "-af", "silencedetect=n=-50dB:d=0.1", "-f", "null", "-"],
        capture_output=True,
        text=True,
    )
    starts = re.findall(r"silence_start: (-?[\d.]+)", result.stderr)
    ends = re.findall(r"silence_end: ([\d.]+)", result.stderr)
    if not starts or not ends or float(starts[0]) > 0.01:
        return 0.0
    return float(ends[0])


def trim_leading_silence(target_dir: Path, music: str) -> tuple[str, float]:
    """Cuts dead air before the music and moves the chart's music offset by the
    same amount, so every cue keeps its place against the music.

    Only charts that carry `musicStartSec` (RHRE3 / remix exports) are
    adjusted; other formats are left untouched. Returns the music file name
    and the seconds removed.
    """
    chart_path = target_dir / "remix.json"
    chart = json.loads(chart_path.read_text())
    source = target_dir / music
    silence = leading_silence(source)
    if "musicStartSec" not in chart or silence < 0.3:
        return music, 0.0

    rate = int(
        subprocess.run(
            ["ffprobe", "-v", "error", "-select_streams", "a:0", "-show_entries",
             "stream=sample_rate", "-of", "csv=p=0", str(source)],
            capture_output=True, text=True, check=True,
        ).stdout.strip()
    )
    # Keep a short breath before the first note; cut on a whole sample.
    samples = int((silence - 0.06) * rate)
    removed = samples / rate
    trimmed = target_dir / "music.flac"
    temporary = target_dir / "music.trimmed.flac"
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-i", str(source), "-af",
         f"atrim=start_sample={samples},asetpts=PTS-STARTPTS", str(temporary)],
        check=True,
    )
    source.unlink()
    temporary.rename(trimmed)
    chart["musicStartSec"] = float(chart["musicStartSec"]) + removed
    chart_path.write_text(json.dumps(chart, indent=2) + "\n")
    return trimmed.name, removed


def update_catalog(level_id: str, folder: str, music: str, slot: int | None) -> int:
    catalog = json.loads(CATALOG.read_text())
    levels = catalog["levels"]
    if any(entry["id"] == level_id for entry in levels):
        fail(f"{level_id} is already in the catalog")
    entry = {
        "id": level_id,
        "package": f"assets/levels/{folder}",
        "chart": "remix.json",
        "music": music,
    }
    if slot is None:
        levels.append(entry)
        position = len(levels)
    else:
        index = slot - 1
        if not 0 <= index <= len(levels):
            fail(f"slot {slot} is outside 1..{len(levels) + 1}")
        if index < len(levels) and levels[index].get("comingSoon"):
            levels[index] = entry
        else:
            levels.insert(index, entry)
        position = slot
    CATALOG.write_text(json.dumps(catalog, indent=2) + "\n")
    return position


def update_pubspec(folder: str, music: str) -> None:
    text = PUBSPEC.read_text()
    lines = [f"    - assets/levels/{folder}/{music}\n", f"    - assets/levels/{folder}/remix.json\n"]
    anchor = "    - assets/levels/catalog.json\n"
    if anchor not in text:
        fail("pubspec.yaml has no assets/levels/catalog.json entry to anchor on")
    missing = [line for line in lines if line not in text]
    PUBSPEC.write_text(text.replace(anchor, anchor + "".join(missing)))


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("source", type=Path)
    parser.add_argument("--slot", type=int)
    parser.add_argument("--name")
    args = parser.parse_args()
    if not args.source.exists():
        fail(f"{args.source} does not exist")

    folder = slugify(args.name or args.source.stem)
    target = ROOT / "assets" / "levels" / folder
    if target.exists():
        fail(f"assets/levels/{folder} already exists; pass --name")

    with tempfile.TemporaryDirectory() as tmp:
        unpacked = unpack(args.source, Path(tmp))
        chart = find_chart(unpacked)
        audio, detected = find_audio(unpacked, chart)

        check = subprocess.run(
            ["dart", "run", "tool/levels/validate_chart.dart", str(chart)],
            cwd=ROOT,
            capture_output=True,
            text=True,
        )
        if check.returncode != 0:
            fail(check.stderr.strip() or check.stdout.strip() or "chart validation failed")
        summary = check.stdout.strip().splitlines()[-1]

        target.mkdir(parents=True)
        shutil.copyfile(chart, target / "remix.json")
        music = install_audio(audio, detected, target)
        music, removed = trim_leading_silence(target, music)

    position = update_catalog(f"bundled:{folder}", folder, music, args.slot)
    update_pubspec(folder, music)
    trimmed = f", trimmed {removed:.2f}s of leading silence" if removed else ""
    print(f"✓ {folder} → slot {position} ({summary}, audio {detected}{trimmed})")


if __name__ == "__main__":
    main()
