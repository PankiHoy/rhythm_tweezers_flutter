# Changelog

All notable changes to Rhythm Tweezers are documented here. Releases follow
[Semantic Versioning](https://semver.org/), with an independent monotonically
increasing Flutter build number after `+`.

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

