#!/bin/bash
# Creates the Python environment every tool in tool/ runs in (tool/.venv,
# git-ignored) and installs the pinned dependencies. Safe to run again.
#
#   tool/setup.sh
#
# Then run tools with tool/.venv/bin/python, e.g.
#   tool/.venv/bin/python tool/sfx/synth_sounds.py list
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
venv="$root/tool/.venv"

[ -x "$venv/bin/python" ] || python3 -m venv "$venv"
"$venv/bin/python" -m pip install --quiet --upgrade pip
"$venv/bin/python" -m pip install --quiet -r "$root/tool/requirements.txt"
command -v ffmpeg >/dev/null || echo "note: install ffmpeg (brew install ffmpeg) for the sound tools" >&2
"$venv/bin/python" -c 'import sys, numpy, PIL; print(f"ready: Python {sys.version.split()[0]}, numpy {numpy.__version__}, Pillow {PIL.__version__}")'
