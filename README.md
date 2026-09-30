<div align="center">

# Rhythm Tweezers

**A timing-first Rhythm Tweezers game architecture built with Flutter.**

![Flutter](https://img.shields.io/badge/Flutter-3.47.2-02569B?logo=flutter&logoColor=white)
![Platforms](https://img.shields.io/badge/platforms-iOS%20%7C%20Android-222222)
![Orientation](https://img.shields.io/badge/orientation-landscape-8A2BE2)
![Status](https://img.shields.io/badge/status-MVP-f49d37)

</div>

## About

Rhythm Tweezers is a focused, single-level rhythm-game prototype for iOS and
Android. It reads the tempo, section layout, music start, hair events, and chart
ending from bundled Rhythm Heaven chart data instead of relying on hardcoded
song timing.

The MVP starts directly in the game, keeps audio and judgement on one timeline,
and reproduces the core short-hair, curly-hair, section reaction, and memory
cover mechanics.

## MVP features

- Archive-driven tempo map with support for tempo changes inside a section.
- Short hairs with perfect, partial, and missed outcomes.
- Curly hairs started by holding and released automatically on the authored
  beat.
- Native SoLoud mixer clock shared by music and scheduled sound effects.
- Input judgement against the audio position rather than Flutter frame time.
- Smooth pincer movement derived from chart BPM and section progress.
- Sprite-based vegetable, face, hair, pincer, and pluck-effect rendering.
- Progressive face reactions and alternating vegetable skins between sections.
- Optional full or partial Remember covers for memory sections.
- Pause/resume handling with a READY/GO count-in after interruptions.
- Landscape-only, full-screen gameplay for iOS and Android.

## Controls and timing

Tap anywhere to pluck a short hair. Press and hold to catch a curly hair; the
game completes the pull automatically at its authored release beat.

| Result | Timing window | Visual outcome |
| --- | ---: | --- |
| Perfect | up to ±45 ms | the complete hair is removed |
| Near | up to ±135 ms | half remains and only the detached half falls |
| Miss | outside the near window | the hair remains; nothing falls |

READY and GO run while playback is stopped. Music, chart time, rendering, and
input judgement then begin from the same zero-time anchor.

## Timing engine

- Tempo always comes from the loaded chart data; the engine has no fallback
  gameplay BPM.
- Bundled Remix JSON charts are read from `remix.json`, including the tempo
  tracker, section markers, hair events, explicit section sounds, and chart
  end. Packed Megamix `C00.bin` parsing remains available for other levels.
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
├── core/            # Cross-feature diagnostics contracts
├── features/
│   ├── gameplay/    # Application, domain, and presentation layers
│   ├── levels/      # Level/chart/audio package and repository port
│   └── settings/    # Persisted gameplay calibration
└── infrastructure/  # SoLoud, RIQ, logging, and preferences adapters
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

### iPhone release launch without a debugger

Open `ios/Runner.xcworkspace`, select the **Runner Release** scheme, and run it
once to install an AOT release build. The installed app can then be opened from
the iPhone home screen without an attached Flutter debugger.

### Bundled level packages

The two test compositions use the same pair-based package layout:

```text
assets/levels/<name>/music.<ext>
assets/levels/<name>/remix.json
```

The current composition is active by default. To switch manually, change
`_activePackage` in
`lib/src/infrastructure/levels/riq/bundled_rhythm_level_repository.dart` to
`_previousPackage`; no level-selection UI is included yet.

## Quality checks

```sh
flutter analyze
flutter test
```

The test suite covers chart parsing, variable-tempo conversion, timing windows,
hold behaviour, audio scheduling, tone sequencing, lifecycle handling, and
sprite-stage rendering.

## Current scope

This repository is an MVP with one bundled level and no level-selection UI.
Planned follow-up work includes user-imported levels, calibration UI, and
broader device-layout tuning. See [the release checklist](docs/release_checklist.md)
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
