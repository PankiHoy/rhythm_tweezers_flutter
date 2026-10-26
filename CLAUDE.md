# Rhythm Tweezers — working notes for Claude

A Flutter rhythm game (iOS first) in the style of Rhythm Heaven's Rhythm
Tweezers: pluck vegetable hairs in the rhythm they grew. The user plays every
build on their iPhone and steers by short instructions, often in Russian;
answer in their language.

## Priorities, in order

1. **Performance** — no allocations, lookups, or indirection in the frame
   loop or input judgement; static layers behind repaint boundaries.
2. **Timing accuracy** — the native audio head is the clock; rules and
   reactions are in beats, never frames.
3. **Extensibility and changeability** — small single-purpose classes,
   injected dependencies, data and tables over code, no god objects.
4. **Order** — consistent structure, naming, and style with the surrounding
   code; docs and tests kept in step with every change.

## Where things are

- [docs/architecture.md](docs/architecture.md) — layers, features, gameplay
  parts, stage rendering, audio, timing model, naming.
- [docs/tooling.md](docs/tooling.md) — environment, checks, running on the
  iPhone, every tool, visual checks, commits, gotchas.
- [docs/roadmap.md](docs/roadmap.md) — what is done and what comes next, in
  the user's order.
- [tool/sfx/README.md](tool/sfx/README.md) — synthesizing and importing
  sounds.
- [CHANGELOG.md](CHANGELOG.md), [docs/versioning.md](docs/versioning.md) —
  strict version rules, enforced by `tool/release/release.py`.

## How to work here

- Flutter is not on `PATH`: `export PATH="$HOME/development/flutter/bin:$PATH"`.
- Before finishing: `dart format`, `flutter analyze` (no issues), `flutter
  test` (all green), plus the tool tests when `tool/` changed.
- New behaviour comes with tests; calibrated values are pinned in tests.
- Ship by building a release and installing it on the iPhone with
  `xcrun devicectl` (see tooling.md). Never use the simulator.
- Do not browse the web or study references without the user's permission;
  do what they ask.
- Commit and push only when asked, to `codex/production-architecture`.
- Keep this file, the docs, and the changelog current when something here
  stops being true.
