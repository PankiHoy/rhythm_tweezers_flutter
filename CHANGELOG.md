# Changelog

Changes a player can notice, per release. Versions, sections, and the bump
each change requires follow [docs/versioning.md](docs/versioning.md), checked
by `tool/release/release.py`.

## Unreleased

## 0.3.0 "Precision Cut" - 2026-10-26

### Added

- Every tap snaps the tweezers, hair or no hair: the jaws shut and they
  jab in towards the vegetable by about a third of a hair, ease back,
  hold, and return to their path, timed on the reference game.
- Normal and Hard modes. Hard has tighter timing windows and the Remember
  leaves (called Mystery Leaves on screen), and opens per level after a
  Perfect on Normal. A mode picker opens from each level tile, and a tile
  shows a badge once Hard is cleared.
- First-launch onboarding: illustrated cards on short and curly hairs, the
  modes, and Mystery Leaves, each with a live stage preview drawn with the
  skin's sprites. Skippable and replayable from the menu; "Let's go!" fades
  into the level list.
- The pause menu and run endings fade the music out instead of cutting it.
- Paging through the onboarding plays a rising sitar run, one note higher
  with every Next, finished by Let's go.

### Changed

- Stage proportions measured on the reference game (Rhythm Tweezers 3):
  the onion is 0.90 of the screen height with its top at the screen edge;
  hairs, tweezers, and curly loops are drawn at the body's sprite scale; the
  beard follows a measured ellipse; turnip and potato keep their own
  proportions; the leaves and hand sit where the reference puts them, with
  the fingers over the stem; and the background fills the screen height with
  its pattern continued at the sides of wide screens.
- The tweezers fly in before each response along the reference game's
  parabola: from above the top-left edge, swinging left and then in to the
  first hair while turning to the beard's angle, instead of appearing at the
  beard. The curly hair keeps its original look, scaled with the stage.
- Normal no longer covers the beard; Remember belongs to Hard.
- Progress is saved per mode under a new key; earlier saves load as Normal.
- The level list's tile row scrolls under the notch and home indicator.
- Rewritten mode and judge copy.
- The menu's tap, denied, and result-line sounds are sitar plucks in the menu
  music's key, matching the other menu sounds; tap is a fuller chikari strum
  as loud as the other buttons.
- A level tile has its own sound, a rising fourth that waits for the mode.
- Mode badges look the same on the title card, the onboarding cards, and
  the level tiles.

### Fixed

- A pluck sound right before a pause was cut off.
- The background's padding could show as a dark edge; only its art is drawn.
- Turnip and potato bodies were stretched to the onion's shape.
- The tweezers now pass under the Remember leaves, as in the reference game,
  instead of being drawn over them.
- Every screen keeps one margin from its edges, so corner buttons no longer
  jump between screens (How to play and Skip sat at different heights and
  sizes, the level list's back button further in).

## 0.2.0 "Salon Opening" - 2026-10-25

### Added

- Level packages as music + `remix.json` pairs, listed in
  `assets/levels/catalog.json` with five slots (three reserved), titles, and
  declarative unlock rules; `groove` unlocks after a Perfect on `classic`.
- App shell: splash screen, title-card main menu, game-select level screen,
  and a route guard for locked levels.
- Gameplay HUD vegetable counter, 0–100 score with Try Again / OK / Superb /
  Perfect ranks, and judge remarks on the results screen.
- Persistent best score, rank, and Perfect per level.
- Pause screen with Resume, Try again, and Levels.
- "Cleared!" celebration, iris-wipe transitions, READY/GO count-in on the beat,
  menu loop, sitar UI phrases, and result jingles.
- App icon, launch screens, Fredoka font, level importer
  (`tool/levels/import_level.py`), and sound importer
  (`tool/sfx/import_sounds.sh`).

### Changed

- Brand copy and skin assets are injected through `AppBrand` and `GameSkin`.
- Stage art is decoded once at startup and shared by menus and gameplay.
- The renderer is split into single-purpose layer renderers.

### Removed

- The packed C00 chart and the hardcoded single-song level repository.

## 0.1.0 - 2026-09-05

### Added

- Data-driven Rhythm Tweezers gameplay backed by packed C00/RIQ charts.
- Sample-accurate SoLoud scheduling for music, cues, and section sounds.
- Normal and curly hair interactions, judgement, scoring, pause/resume, and
  automatic lifecycle pausing.
- Sprite-based onion, hair, tweezers, reaction, and Remember-cover rendering.
- Feature-first MVVM architecture with domain, application, presentation, and
  infrastructure boundaries prepared for levels, library, and settings.
- Precomputed Remember-cover eligibility and performance-focused frame loop.
- Automated analysis and test workflow.

### Changed

- Reorganized the MVP into production-oriented feature modules with explicit
  dependency injection and narrow listener ownership.
- Tightened gameplay timing, visual placement, audio synchronization, and
  malformed-level validation.

