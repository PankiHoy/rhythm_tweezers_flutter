# Roadmap

## Product direction

Rhythm Tweezers should become a small level-based rhythm game where each
composition is a self-contained pair of music and Remix chart data. New levels
should eventually be generated and imported in the same package format.

## Priority order

### P0 — gameplay HUD

- Add score display and/or a clear current-section indicator to the gameplay
  screen.
- Make the player's current progress understandable without leaving gameplay.

### P1 — app shell and progression

- Add a splash screen.
- Add a minimum splash-screen display duration.
- Design and implement the main menu.
- Design and implement the level-selection screen.
- Expose the two bundled compositions as levels:
  - Level 1 — previous composition.
  - Level 2 — current composition.
- Lock Level 2 until Level 1 has been completed with a perfect result.

### P2 — pause and navigation

- Add a Restart button to the pause screen.
- Add an Exit button from pause.
- Let Exit return to the main menu or level selection screen as appropriate.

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

## Current bundled fixtures

```text
assets/levels/current/
├── music.mp3
└── remix.json

assets/levels/previous/
├── music.flac
└── remix.json
```

The current composition remains the manually active level until the level
selection UI is implemented.
