# Tooling and workflow

How the project is built, checked, run, and extended, and what every tool in
`tool/` is for. Kept current with the code; when a workflow changes, this
file changes in the same commit.

## Environment

| What | Where / version |
| --- | --- |
| Flutter | 3.47.2 at `~/development/flutter` (not on `PATH`: `export PATH="$HOME/development/flutter/bin:$PATH"`) |
| Dart | bundled with Flutter |
| Xcode | for iOS release builds and `xcrun devicectl` |
| ffmpeg | `brew install ffmpeg` (sound tools) |
| Python tools | `tool/setup.sh` → `tool/.venv` (git-ignored) with the pins in `tool/requirements.txt`; the system Python is 3.9 |

## Everyday checks

Run before every commit; CI runs the same (`.github/workflows/ci.yml`).

```bash
dart format lib test tool          # style; CI fails on unformatted lib/test
flutter analyze                    # must report "No issues found!"
flutter test                       # every test; CI also enforces 75 % line coverage
tool/.venv/bin/python -m unittest discover -s tool/sfx/tests       # sound tools
python3 -m unittest discover -s tool/release/tests                 # release tool
python3 tool/release/release.py check                              # versions agree
```

`dart fix --apply --code=directives_ordering lib` (one directory per run) sorts imports when the
analyzer asks for it.

## Running on the iPhone

The game is tested on a physical iPhone only, never in the simulator.
`flutter run` does not launch on the device; build and install instead:

```bash
flutter build ios --release
xcrun devicectl list devices                     # find the device id
xcrun devicectl device install app --device <id> build/ios/iphoneos/Runner.app
xcrun devicectl device process launch --device <id> com.groovetweezers.rhythmTweezers
```

- Signing: automatic, with the personal team `J5KZWD7PSW` (set as
  `DEVELOPMENT_TEAM` in `ios/Runner.xcodeproj`). A free personal team's
  profile lasts 7 days; rebuild and reinstall when it expires.
- "Profile has not been explicitly trusted": trust the developer on the phone
  (Settings → General → VPN & Device Management).
- "Device was not, or could not be, unlocked" or "could not locate a device":
  unlock the phone, wait a few seconds, and retry.
- An app signed by another team cannot be upgraded in place; uninstall it
  first (`xcrun devicectl device uninstall app --device <id> <bundle id>`).

## Tools

### `tool/sfx` — sounds

The menu sounds are synthesized from code (a sitar model and a catalog of
recipes, reproducible from seeds); recorded sounds are imported by role.
Everything is in [tool/sfx/README.md](../tool/sfx/README.md).

```bash
tool/.venv/bin/python tool/sfx/synth_sounds.py list
tool/.venv/bin/python tool/sfx/synth_sounds.py preview <role…> --out <dir>
tool/.venv/bin/python tool/sfx/synth_sounds.py install <role…>
tool/.venv/bin/python tool/sfx/synth_sounds.py check
tool/sfx/import_sounds.sh <folder>
```

### `tool/levels` — levels

```bash
python3 tool/levels/import_level.py <.riq | .rhre3 | .zip | folder> [--slot N] [--name NAME]
dart run tool/levels/validate_chart.dart path/to/remix.json
```

`import_level.py` unpacks a level, validates its chart with the game's own
parser, copies chart and music into `assets/levels/<name>/`, trims leading
silence from the music (shifting the chart's offset to match), and updates
`assets/levels/catalog.json` and `pubspec.yaml`.

### `tool/release` — versions

```bash
python3 tool/release/release.py status          # version and the bump the changelog requires
python3 tool/release/release.py check --tags    # pubspec, changelog, tags agree (CI runs check)
python3 tool/release/release.py cut minor --name "Name"   # or: cut patch / cut major
python3 tool/release/release.py build           # next build number for another upload
```

Standard library only. The rules are in [versioning.md](versioning.md).

### `tool/app_icon` — app icon

```bash
flutter test tool/app_icon/render_app_icon_test.dart   # renders masters to build/app_icon
tool/.venv/bin/python tool/app_icon/export_app_icons.py # writes the iOS and Android sets
```

## Checking visuals without the phone

Rendering is verified offscreen. For a look at a scene, write a throwaway
`flutter test` under `test/` that paints it with the real atlases
(`GardenAssets.load`, `GardenPainter`, `StageBackgroundPainter`) to a PNG in
the session's scratch directory, read the PNG, and delete the test before
committing. Text needs the bundled font loaded (`FontLoader('Fredoka')`), and
image decoding needs `tester.runAsync`. Anything worth keeping becomes a real
test with pixel or geometry assertions instead.

## Calibrating against the reference

Stage proportions, the tweezers' flight, the snap, and the leaves were fitted
to measurements of the reference game (positions found by pixel analysis of
16:9 frames, then least-squares fits) and are pinned in tests. Looking up or
measuring the reference again is done only when the user asks for it.

## Commits, versions, branches

- Work happens on `codex/production-architecture`; push there.
- Commit messages: a conventional subject (`feat:`, `fix:`, `refactor:`,
  `docs:`, `chore:`), then a body grouped by area, ending with the co-author
  line the session asks for.
- Every change a player can notice goes into `CHANGELOG.md` under
  "Unreleased" in the right section, in the same commit; internal work
  (refactors, docs, tests, tools) is not logged.
- Releases are cut only with `tool/release/release.py` by the rules in
  [versioning.md](versioning.md): the changelog decides the bump, minor
  releases get a name, the build number goes up by one, the release commit
  is `chore(release): vX.Y.Z "Name"` with an annotated tag `vX.Y.Z`.
- The plan lives in [roadmap.md](roadmap.md); finished items move to "Done".

## Gotchas

- `rm` with a shell variable in the path is blocked by Claude Code's safety
  check; write `"${DIR:?}"/file` or a literal path.
- numpy is not installed system-wide; always use `tool/.venv/bin/python` for
  the tools.
- The playtest switch `AppComposition.unlockPolicy` currently opens every
  level and mode; it is turned off with the stars work.
