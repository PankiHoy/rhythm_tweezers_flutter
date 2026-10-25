# Roadmap

## Product direction

Rhythm Tweezers should become a small level-based rhythm game where each
composition is a self-contained pair of music and Remix chart data. New levels
should eventually be generated and imported in the same package format.

## Priority order

### P0 — gameplay HUD ✅

- Vegetable counter in the bottom-left corner, as in the reference game
  (vegetables left, including the current one).
- 0–100 score with Try Again / OK / Superb / Perfect ranks and judge remarks on
  the results screen.

### P1 — app shell and progression ✅

- Splash screen with a 1.6 s minimum display time; native launch screens use
  the same colour.
- Title-card main menu and game-select style level screen.
- Five catalog slots in `assets/levels/catalog.json`: slots 1–3 are reserved
  ("coming soon" silhouettes), slot 4 is `classic`, slot 5 is `groove`. The
  level number is the position in the manifest.
- `groove` unlocks after a Perfect on `classic`; progress persists per level.

### P2 — pause and navigation ✅

- The pause screen has Resume, Try again, and Levels.
- The results and error screens also return to level selection.

### Polish ✅

- "Cleared!" end-of-level celebration in the reference style, timed from the
  last vegetable rather than the chart end.
- Random iris-wipe transition into and out of levels.
- Sound set: original sitar phrases for Play, Back, level start, Resume, and
  exit to levels; synthesized taps; Indian menu loop; READY/GO voice locked
  to the beat (retries and resumes only); fanfare, cheer, and result jingles.
- App icon, level importer (`tool/levels/import_level.py`), and sound
  importer (`tool/sfx/import_sounds.sh`).

### Next up

- Fill slots 1–3 with levels (import community `.riq` / `.rhre3` files),
  play all five, then reorder the manifest by difficulty.
- Turn off the playtest switch (`AppComposition.unlockPolicy`) so the
  unlock rules apply again, and decide each level's unlock rule.
- New result sounds: a cheer for Superb, a bigger one for Perfect, a plain
  default for OK; revisit the end-of-level melody.

### P3 — game modes

- Add Normal mode.
- Add Hard mode.
- In Hard mode, enable the Remember mechanic with the leaf/cover overlay.
- Define how mode completion and progression are stored independently.

### P4 — importing user levels

- Let the user add a music + Remix JSON pair directly from the phone.
- Validate the package before it becomes selectable.
- Support the established pair contract:

  ```text
  level/
  ├── music.<supported audio extension>
  └── remix.json
  ```

- Keep parsing, validation, audio offset, section cues, long-hair timing, and
  completion sounds data-driven.

### P5 — first-launch onboarding

- Add onboarding for new players only.
- Explain perfect short-hair tapping.
- Explain holding for long-hair cues.
- Explain Normal and Hard modes.
- Explain the Remember mechanic.

### P6 — level authoring pipeline

- Generate new levels in the same Remix package format.
- Keep generated music and chart data as a validated pair.
- Add fixture/golden checks so generated levels cannot silently lose tempo,
  section, long-hair, or completion-cue information.

### Asset replacement

- Replace the placeholder skin (third-party sprites and sounds) with original
  or licensed assets, and move the atlas region table into the skin.
- Replace the working brand (name, rank terms) in `default_brand.dart`.

## Current bundled fixtures

```text
assets/levels/catalog.json
assets/levels/classic/   # previous composition, slot 4
├── music.flac
└── remix.json
assets/levels/groove/    # current composition, slot 5
├── music.mp3
└── remix.json
```
