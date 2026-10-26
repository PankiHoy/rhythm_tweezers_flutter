# Sound tools

The game has two kinds of sounds:

- **Synthesized** — made here from code: the sitar phrases and the short
  feedback plucks of the menus. Every one is described in
  [`synth/catalog.py`](synth/catalog.py) and renders the same samples every
  time.
- **Imported** — recorded or licensed files (the count-in voices, fanfare,
  cheer, result jingles, menu loop), brought in with
  [`import_sounds.sh`](import_sounds.sh).

The app finds both by role at the paths the skin names
(`lib/src/infrastructure/skins/placeholder_skin.dart`), so replacing a sound
never needs a code change.

## Setup

```bash
tool/setup.sh
```

Creates `tool/.venv` (git-ignored) with the pinned dependencies from
[`tool/requirements.txt`](../requirements.txt). `ffmpeg` (`brew install ffmpeg`) is
needed to write the FLAC files. The system Python on this Mac is 3.9, which
is why numpy is pinned to 2.0.2.

## Synthesized sounds

```bash
tool/.venv/bin/python tool/sfx/synth_sounds.py list                 # what exists
tool/.venv/bin/python tool/sfx/synth_sounds.py preview tap --out DIR  # WAV to listen to
tool/.venv/bin/python tool/sfx/synth_sounds.py install tap          # into assets/
tool/.venv/bin/python tool/sfx/synth_sounds.py check                # assets match recipes
tool/.venv/bin/python -m unittest discover -s tool/sfx/tests        # tests
```

Installed files are 16-bit mono FLAC at 48 kHz, the mixer's native rate.

### Layout

| File | Job |
| --- | --- |
| `synth/signal.py` | Sample rate, mixing, DC blocking, normalizing, fades, WAV writing. |
| `synth/sitar.py` | The instrument: a Karplus-Strong string with a jawari bridge (the buzz), meend glides, a sympathetic Sa drone, and a `Touch` (decay, sparkle, softness, drone) for how it is played. |
| `synth/catalog.py` | Every sound: role, asset path, description, recipe, level, fade, grouped in families. |
| `synth/render.py` | Turns a family's recipes into finished signals from its seed. |
| `synth_sounds.py` | The command line above. |
| `tests/test_synth.py` | Reproducibility, levels, clean starts and ends, family safety, assets in sync. |

### Families and seeds

A family renders its sounds in order from one random stream (the pick's
noise burst draws from it). That keeps every sound reproducible, with one
rule: **never reorder or insert into a family — only append, or start a new
family with a new seed.** Changing a recipe changes only that sound and the
ones after it in its family; `check` and the tests catch any file left out of
date.

Families: `navigation` (seed 9, the phrases), `feedback` (seed 21, short
answers to a touch), `steps` (seed 33, one rung per scale degree for
`UiAudio.playStep`, built from `sitar.SCALE`).

The `navigation` family reproduces, sample for sample, the phrases approved
before this tool existed (seed 9, original order).

### Style

- One instrument and one key: sitar, Sa = C, the menu music's Khamaj-like
  scale (C F G Bb), so every sound reads as part of the set.
- Phrases (confirm, back, level start, resume, exit) are 0.7–1.5 s with the
  drone; feedback (tap, denied, result line) is a strum or a pluck or two
  under 0.45 s, so fast repeats never smear.
- Each sound says what its button does: Play rises and resolves (a scene
  starts), Back is its mirror, a tap is a neutral strum (something opens,
  nothing is decided), denied is the one sour step.
- Loudness: compare the RMS of the first 150 ms; a sound heard often (tap)
  sits level with the phrases (about −25 dB), not under them.
- Instant attack, no leading silence. Peaks between −5 and −12 dBFS by role;
  errors sit low and dull (`softness`), ticks high and quiet.
- Without listening, compare a new sound with the approved ones by its
  spectral centroid over the first 80 ms (about 3–5 kHz) and how fast it
  decays.

### Adding a sound

1. If the app needs a new role, add it to `UiSound`/`UiSoundKit` (or
   `SoundKit`), the skin, and `import_sounds.sh`'s role list.
2. Append a `Sound` to a family in `catalog.py` (or add a family with a new
   seed to `FAMILIES`).
3. `preview` it, then `install` it, then run `check` and the tests.

## Imported sounds

```bash
tool/sfx/import_sounds.sh path/to/folder
```

Files named after their role (`tap.wav`, `menu_music.ogg`, …) are converted
to FLAC at the skin's paths; the menu loop is trimmed, loudness-matched, and
cross-faded into a seamless loop. Imported files are 44.1 kHz.
