# Architecture

The codebase uses feature-first MVVM with domain and infrastructure boundaries.
It follows Flutter's current separation-of-concerns guidance while keeping the
rhythm loop smaller than a generic state-management framework would make it.

## Dependency direction

```text
presentation -> application -> domain
       ^               ^
       |               |
 composition root -> infrastructure
```

- `app` owns the root widget and `go_router` route table. New menu, library,
  and settings routes belong here, not inside gameplay.
- `bootstrap` is the composition root. It is the only place where production
  adapters are selected and injected.
- `features/*/domain` contains immutable models and deterministic rules.
- `features/*/application` contains ports and orchestration utilities.
- `features/*/presentation` contains screens, view models, widgets, and the
  allocation-conscious canvas renderer.
- `infrastructure` implements ports with SoLoud, packed C00/RIQ parsing,
  SharedPreferences, and developer logging.

Domain and application code never import plugin implementations. Tests replace
every port with a small fake. Adding an imported-level repository, cloud library,
or crash-reporting adapter does not change gameplay rules.

`RhythmLevelRepository` returns one coherent immutable package: level identity,
chart, and audio source. Bundled assets and future sandboxed local files use the
same port, so music cannot accidentally remain hardcoded while only the chart is
swapped.

The bundled fixtures follow a pair-based layout under `assets/levels/`: each
composition owns one `remix.json` and one music file. The repository keeps one
manual active-package constant until level selection is introduced.

## State and listener ownership

`GameplayViewModel` deliberately does not extend `ChangeNotifier`. It exposes
two channels with different frequencies:

- `uiState` is a `ValueListenable<GameplayUiState>` for loading, READY/GO,
  pause, result, and typed failure transitions. Overlay widgets rebuild only
  when this coarse state changes.
- `frameRepaint` is a frame-only `Listenable`. `CustomPainter` consumes it
  directly, so a 60/120 Hz game frame does not rebuild the widget tree.

`GameplayScreen` owns one view model, one ticker, and lifecycle observation.
All listeners are removed and all native audio resources are disposed with the
route. Future screens own their own view models, so adding routes does not add
listeners to the gameplay frame loop.

## Rhythm timing model

A beat is musical chart space. Its wall-clock length is derived from the tempo
map: at 120 BPM one beat is 500 ms, while at 240 BPM it is 250 ms. A frame is
only one display refresh (for example about 16.67 ms at 60 Hz or 8.33 ms at
120 Hz). Gameplay rules are expressed in beats and converted through
`BeatTimeline`; they never count rendered frames.

The native SoLoud song head is authoritative. Pointer input reads that position
directly, adds the persisted user calibration offset, and passes the result to
`GameSession`. Calibration therefore changes judgement only; it cannot shift
music, hair growth, the pincer, or scheduled effects.

For smooth rendering, `GameplayClock` interpolates with a monotonic stopwatch.
Every eighth frame it compares its estimate with the native song head. Drift
under 24 ms is corrected gradually; larger discontinuities snap to audio. This
clock is visual only and cannot influence judgement. The native clock is read
only on those correction frames; input still performs one immediate native read
so judgement never waits for a rendered frame.

There is no timer per cue. The chart is compiled into an ordered native audio
schedule before playback. The frame loop does constant-size work: update one
clock, advance cue state, and repaint one canvas. Asset decode, chart parse,
route construction, preference I/O, and audio preparation all happen outside
the active game loop. Miss expiry returns a scalar signal instead of allocating
a result list every frame, section-final cue lookup is precomputed, and the
static background is isolated from the changing gameplay canvas.

Remember-cover eligibility is also compiled before playback. Each section is
split by its authored visual progress: a side is coverable only when it contains
at least three hairs. Empty and sparse sections are never covered, and a full
cover degrades to the only meaningful side when just one half qualifies. The
renderer performs a single map lookup and no hair counting while playing.

## Chart ownership and validation

The archive owns tempo, section boundaries, cue timing, hold duration, section
completion-sound beats, and end position. `BeatTimeline` supports tempo changes
inside sections. Packed C00 charts are rebased against their actual music-play
command, not a hardcoded offset. JSON RIQ input is bounded and validated before
conversion; the Remix export variant reads `trackers.tempos`, `musicStartSec`,
hair growth events, `cashier` completion markers, and `special_endEntity`.
Malformed or oversized input becomes a typed level-load failure instead of
partially starting a session.

`RhythmChart`, `RhythmSection`, and their collections are immutable snapshots.
The same snapshot feeds scheduling, judgement, and rendering, preventing one
subsystem from observing a modified chart.

## Naming

Dart files use `lower_snake_case.dart`; types use `UpperCamelCase`; members and
locals use `lowerCamelCase`; private declarations start with `_`. File and class
names therefore differ only in syntax: `gameplay_view_model.dart` contains
`GameplayViewModel`. This is the Dart/Flutter convention and keeps imports
portable across case-sensitive filesystems.

## Failure handling

Expected startup failures are represented by `GameplayFailure` subtypes and
shown as stable user-facing messages. Their original error and stack trace go
through `AppLogger`. Framework and platform-zone failures are also forwarded to
that port. Production crash reporting can replace the logger adapter in the
composition root without leaking a vendor SDK into features.
