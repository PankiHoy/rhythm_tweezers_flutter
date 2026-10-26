<div align="center">

# Rhythm Tweezers

**A timing-first Rhythm Tweezers game architecture built with Flutter.**

![Flutter](https://img.shields.io/badge/Flutter-3.47.2-02569B?logo=flutter&logoColor=white)
![Platforms](https://img.shields.io/badge/platforms-iOS%20%7C%20Android-222222)
![Orientation](https://img.shields.io/badge/orientation-landscape-8A2BE2)
![Status](https://img.shields.io/badge/status-MVP-f49d37)

</div>

## About

Rhythm Tweezers is a small level-based rhythm game for iOS and Android. It reads the tempo, section layout, music start, hair events, and chart
ending from bundled Rhythm Heaven chart data instead of relying on hardcoded
song timing.

The app opens on a splash screen, then a main menu and a level-selection screen.
Gameplay keeps audio and judgement on one timeline and reproduces the core
short-hair, curly-hair, section reaction, and memory cover mechanics.

## MVP features

- Archive-driven tempo map with support for tempo changes inside a section.
- Short hairs with perfect, partial, and missed outcomes.
- Curly hairs started by holding and released automatically on the authored
  beat.
- Native SoLoud mixer clock shared by music and scheduled sound effects.
- Input judgement against the audio position rather than Flutter frame time.
- Smooth pincer movement derived from chart BPM and section progress.
- Sprite-based vegetable, face, hair, pincer, and pluck-effect rendering, with
  proportions calibrated on the reference game.
- The tweezers fly in along a parabola before each response and snap and jab
  in towards the vegetable on every tap, hair or no hair.
- Progressive face reactions and alternating vegetable skins between sections.
- Normal and Hard modes per level. Hard tightens the timing windows and adds
  full or partial Remember covers ("Mystery Leaves") over the beard; it opens once the level is
  perfected on Normal. Best results are kept per mode.
- First-launch onboarding: illustrated cards (short hairs, curly hairs,
  Normal, Hard, Mystery Leaves) with live stage previews. It can be skipped
  and replayed from the menu.
- Pause/resume handling with a READY/GO count-in after interruptions.
- Landscape-only, full-screen gameplay for iOS and Android.
- Splash screen with a minimum display time; a title-card main menu (sky,
  garden bed of the skin's vegetables hopping to the beat); and a game-select
  style level screen (striped backdrop, ribbon header, illustrated sticker
  tiles with a best-rank stamp, mystery silhouettes for locked levels).
- Two bundled levels; Level 2 unlocks after a Perfect on Level 1 (Normal).
  Choosing a level pops a mode picker with each mode's best result.
- In-game HUD in the reference style: a vegetable counter in the bottom-left
  corner showing how many vegetables are left, including the current one.
- Judge-style results: a name tag, up to three remarks revealed in turn, and a
  Try Again / OK / Superb / Perfect stamp. Best results persist per level and
  mode.
- A "Cleared!" celebration right after the last vegetable, over the musical
  outro (burst, cheering vegetables, confetti, fanfare and cheer). The results
  follow once the song ends, never later than the chart end, with a white
  flash.
- Pause menu with Resume, Try again, and Levels.
- Menu music, synthesized sitar menu sounds, READY/GO voice cues locked to the
  song's beat grid (scheduled on the native audio clock, also after a pause),
  and result jingles; the music fades on pause and at the end of a run.
  Gameplay taps never play UI sounds.
- Iris-wipe transition into and out of a level, with a random shape
  (circle, star, heart, onion).

## Controls and timing

Tap anywhere to pluck a short hair. Press and hold to catch a curly hair; the
game completes the pull automatically at its authored release beat.

| Result | Normal | Hard | Visual outcome |
| --- | ---: | ---: | --- |
| Perfect | up to ±45 ms | up to ±35 ms | the complete hair is removed |
| Near | up to ±135 ms | up to ±100 ms | half remains and only the detached half falls |
| Miss | outside | outside | the hair remains; nothing falls |

The score runs from 0 to 100: a perfect pluck is worth two points, a near
pluck one, and a miss none. The score is rounded down, so only an all-perfect
run reaches 100. Below 60 is Try Again, 60–79 is OK, 80 and above is Superb.
A Perfect means every hair was plucked in the perfect window.

READY and GO run while playback is stopped. Music, chart time, rendering, and
input judgement then begin from the same zero-time anchor.

## Timing engine

- Tempo always comes from the loaded chart data; the engine has no fallback
  gameplay BPM.
- Bundled Remix JSON charts are read from `remix.json`, including the tempo
  tracker, section markers, hair events, explicit section sounds, and chart
  end.
- Beat/time conversion uses precomputed tempo segments and binary search.
- Automatic sound effects are scheduled ahead on the native mixer timeline.
- Reactive sounds use preloaded voices and never perform file work on input.
- Rendering follows a monotonic clock that is periodically corrected against
  the native audio head.
- The authored tick grid caps rhythmic one-shot length so dense charts cannot
  make voices overlap uncontrollably.

More detail is available in [the architecture notes](docs/architecture.md).

## Architecture

```text
lib/src/
├── app/             # Material app and route table
├── bootstrap/       # Composition root and production dependency wiring
├── core/
│   ├── audio/       # UI sound port
│   ├── branding/    # Product name, judge copy, rank labels
│   ├── diagnostics/ # Logging contract
│   ├── skin/        # Swappable sprite and sound asset manifest
│   └── ui/          # Theme tokens, typography, transitions, shared widgets
├── features/
│   ├── gameplay/     # Session, scoring, stage renderer, HUD, results
│   ├── level_select/ # Level tiles, lock state, mode picker
│   ├── levels/       # Catalog, unlock rules, modes, level packages
│   ├── menu/         # Main menu
│   ├── onboarding/   # First-launch explainer cards
│   ├── progress/     # Best results per mode and persistence port
│   ├── settings/     # Persisted gameplay calibration
│   └── startup/      # Splash and warm-up
└── infrastructure/   # SoLoud, bundled levels, skins, preferences adapters

tool/                 # Sound synthesis, level import, app icon (docs/tooling.md)
```

Concrete adapters are bound only in the composition root. The gameplay view
model receives abstractions through constructor injection, exposes separate
low-frequency UI state and frame repaint signals, and owns all session
mutations. Navigation is route-based so menu, library, and settings features can
be added without coupling them to gameplay.

## Run locally

Prerequisites:

- Flutter SDK compatible with Dart `^3.13.2`
- Xcode for iOS or Android Studio/Android SDK for Android

```sh
flutter pub get
flutter run
```

The app is configured for landscape orientation.

### On an iPhone

Build a release and install it with `xcrun devicectl`; the exact commands,
signing, and troubleshooting are in [docs/tooling.md](docs/tooling.md).

### Bundled level packages

Each level is a folder with one chart and one music file, listed in
`assets/levels/catalog.json`:

```text
assets/levels/catalog.json
assets/levels/classic/{music.flac, remix.json}   # slot 4
assets/levels/groove/{music.mp3,  remix.json}    # slot 5
```

The manifest sets the order (the level number is the position), optional
titles, and unlock rules (`"unlock": {"perfect": "<level id>"}`). An entry
with `"comingSoon": true` reserves a slot shown as a silhouette.

To import a community level (an RHRE3 `.rhre3`, a Heaven Studio `.riq`, a
`.zip`, or a folder with a chart and its music):

```sh
python3 tool/levels/import_level.py path/to/level.riq --slot 2
```

The importer finds the chart and audio (format detected by content),
validates the chart with the game's own parser
(`dart run tool/levels/validate_chart.dart`), copies both into
`assets/levels/<name>/`, fills the given catalog slot (or appends), and adds
the files to `pubspec.yaml`. Leading silence in the music is trimmed on a
whole sample and the chart's `musicStartSec` is shifted by the same amount,
so a level starts playing at once and every cue keeps its music time. To add a bundled level, add a folder,
an entry in the manifest, and its files to `pubspec.yaml`.

### Replacing branding and assets

The name, logo lines, judge name, remarks, and rank labels are in
`lib/src/core/branding/default_brand.dart`. Gameplay sprites and sounds are
listed in a `GameSkin` (`lib/src/infrastructure/skins/placeholder_skin.dart`).
Both are picked in `lib/src/bootstrap/app_composition.dart`, so moving to
original assets or a new name means adding a new brand or skin and changing
one binding there. Menu and HUD art (the onion mascot, backdrop, and buttons)
is drawn in code with the bundled Fredoka font (SIL OFL) and does not use
third-party sprites.

Sound sources are listed in [assets/sfx/CREDITS.md](assets/sfx/CREDITS.md).
Every sound is named in the skin (`SoundKit` and `UiSoundKit`). The menu's
sitar sounds are synthesized by `tool/sfx` (see
[tool/sfx/README.md](tool/sfx/README.md)). To replace sounds with files,
put files named after their role (`tap`, `back`, `denied`, `confirm`,
`level_start`, `resume`, `exit_to_levels`, `result_line`, `rank_try_again`, `rank_ok`, `rank_superb`,
`rank_perfect`, `ready`, `go`, `cleared_fanfare`, `cheer`, `menu_music`; any
format ffmpeg reads) in one folder and run:

```sh
tool/sfx/import_sounds.sh path/to/folder
```

The app icon combines the brand mascot with the skin's background, curly-hair,
and tweezers sprites. To regenerate it for iOS and
Android (including the Android adaptive icon):

```sh
flutter test tool/app_icon/render_app_icon_test.dart
tool/.venv/bin/python tool/app_icon/export_app_icons.py   # after tool/setup.sh
```

## Quality checks

```sh
dart format lib test tool
flutter analyze
flutter test
tool/.venv/bin/python -m unittest discover -s tool/sfx/tests
```

The test suite covers chart parsing, the level catalog, variable-tempo
conversion, timing windows, hold behaviour, scoring and judge remarks, progress
persistence and unlocks, audio scheduling, tone sequencing, lifecycle handling,
HUD update frequency, sprite-stage rendering, game modes and their unlocks,
onboarding cards, the calibrated stage proportions and tweezers motion, and
the splash, level-select, mode-picker, onboarding, results, and locked-route
flows. The sound tools have their own tests, including a check that every
installed sound matches its recipe.

## Current scope

Two bundled levels are playable through the menu in Normal and Hard. Next come
stars and mastery, then the levels, bosses, and district map; see
[the roadmap](docs/roadmap.md). See [the release checklist](docs/release_checklist.md)
for the external credentials, licensed assets, and store metadata still needed.

## Versioning

Releases follow Semantic Versioning. The project remains in the `0.x` active
development line until its level format and production behavior are stable.
Each distributed mobile build also receives a monotonically increasing Flutter
build number. See [the versioning policy](docs/versioning.md) and
[the changelog](CHANGELOG.md).

## Asset notice

This is an unofficial fan-made prototype and is not affiliated with or endorsed
by Nintendo. Rhythm Heaven, its characters, artwork, music, and sound effects
belong to their respective rights holders. The presence of third-party assets
in this repository does not grant permission to redistribute or commercially
use them. Replace them with properly licensed original assets before publishing
the game.
