# Architecture

The codebase uses feature-first MVVM with domain and infrastructure boundaries.
It follows Flutter's current separation-of-concerns guidance while keeping the
rhythm loop smaller than a generic state-management framework would make it.

The guiding priorities, in order: **performance** and **timing accuracy**
(it is a rhythm game), then **extensibility** and **changeability** (small
parts with one job, injected dependencies, data over code), then
**consistency** of structure, naming, and style.

## Dependency direction

```text
presentation -> application -> domain
       ^               ^
       |               |
 composition root -> infrastructure
```

- `app` owns the root widget and the `go_router` route table
  (`/` splash → `/menu` → `/onboarding` → `/levels` →
  `/play/:levelId?mode=hard`). A route redirect keeps locked levels and modes
  from opening through a deep link. Screens take navigation callbacks and
  never import the router.
- `bootstrap` is the composition root. It is the only place where production
  adapters are selected and injected, and where the brand and skin are chosen.
- `features/*/domain` contains immutable models and deterministic rules.
- `features/*/application` contains ports and orchestration utilities.
- `features/*/presentation` contains screens, view models, widgets, and the
  allocation-conscious canvas renderer.
- `core` holds what every feature shares without knowing about features:
  the brand copy (`AppBrand` via `BrandScope`), the skin asset manifest
  (`GameSkin`), theme tokens (`RhythmPalette`, `RhythmType`), transitions, and
  shared widgets.
- `infrastructure` implements ports with SoLoud, the bundled level catalog,
  RIQ/Remix chart parsing, SharedPreferences, and developer logging.

Domain and application code never import plugin implementations. Tests replace
every port with a small fake. Adding an imported-level repository, cloud
library, or crash-reporting adapter does not change gameplay rules.

## Features

| Feature | Owns |
| --- | --- |
| `startup` | Splash and the warm-up behind it (`AppStartup`). |
| `menu` | The title-card main menu. |
| `onboarding` | First-launch explainer cards and their completion flag. |
| `levels` | Level identity, catalog, charts, unlock rules, `GameMode`, and how levels and modes are named and badged. |
| `level_select` | The level list, its view model, and the mode picker. |
| `gameplay` | Running a level: rules, audio port, stage scene, renderer, overlays. |
| `progress` | Results, best-per-mode progress, and its storage port. |
| `settings` | Gameplay settings such as input calibration. |

## Levels

`RhythmLevelRepository` returns one coherent immutable package: level
identity, chart, and audio source. Bundled assets and future sandboxed local
files use the same port, so music cannot accidentally remain hardcoded while
only the chart is swapped.

The bundled fixtures follow a pair-based layout under `assets/levels/`: each
level owns one `remix.json` and one music file. `assets/levels/catalog.json`
lists them in order with titles and unlock rules. `BundledLevelLibrary` checks
the manifest and implements both `LevelCatalogRepository` and
`RhythmLevelRepository`. `LevelLibrary` loads the catalog once during the
splash so routes and view models can read it synchronously afterwards.

## Progress, unlocks, and modes

`LevelResult` (score 0–100, rank, perfect flag) comes from `PerformanceReview`
when a run ends. `LevelProgressStore` is the in-memory source of truth.
Recording a result is synchronous, so the results screen can show a new best
or an unlock straight away; writes to SharedPreferences are serialized in the
background, and a failed write is logged without losing the session's result.

`GameMode` (levels domain) names a difficulty; `ModeRules` (gameplay domain)
says what it changes: the `TimingWindows` handed to `GameSession` and whether
`GameplayRun` builds Remember covers. The view model receives the mode with
the level and keeps it for retries; `LevelOutro` records the result under it.
`ProgressSnapshot` keeps one map of best results per mode
(`progress.modes.v2`; older saves load as Normal).

Unlock rules are declarative (`UnlockRequirement`) and are evaluated against
a `LevelCompletionLookup` that answers per mode, so the catalog never depends
on how progress is stored and a Hard clear never satisfies a Normal rule.
`LevelUnlockPolicy` is asked by the route guard, the level list, and the mode
picker alike; it carries the playtest "unlock all" switch, and
`modeRequirement` expresses "Hard after a Normal Perfect" as an ordinary
`PerfectClearRequirement`.

## Gameplay building blocks

One level screen is assembled from small parts with one job each:

| Part | Layer | Responsibility |
| --- | --- | --- |
| `GameplayLevelPreparer` | application | Load settings and the level package, ready the audio engine, turn problems into typed failures. |
| `GameplayRun` | application | Rule state of one play-through: session, tone ladder, remember covers, performance end. Built per (re)start and never reset. |
| `LevelOutro` | application | Judge the finished run, record the result, hold the celebration until the song is over. |
| `SongEndSignal` | application | Tell the outro when the song ended, bounded by a timeout. |
| `GameplayClock` | application | Smooth visual clock corrected against the audio head. |
| `StageScene` | presentation | Project position and judged input into what the stage shows. The renderer sees it only as `StageSceneView`. |
| `StageSectionLayout`, `StageReactions` | presentation | Per-chart lookups compiled once; per-run reactions (plucks, taps, catch-up) stored in beats. |
| `GameplayViewModel` | presentation | Sequence the phases (loading, count-in, play, pause, celebration, results) against the audio engine. |
| `PlayableStage` | presentation | The stage widget with single-finger input, the frame ticker while playing, and a pause when the app leaves the foreground. |
| `GameplayScreen` | presentation | Owns the view model and the retry wipe, and puts the overlay over `PlayableStage`. |

The view model holds no rules and draws nothing. A retry replaces the run and
the scene's per-run state as whole objects, so no field of an earlier attempt
can survive by being forgotten in a reset method.

## Stage rendering

`GardenPainter` only composes layers, in this order: bodies, hairs, face,
tweezers, Remember cover (which hides the tweezers, as in the reference game),
and the incoming vegetable's face during a slide. `HairRenderer`,
`TweezersRenderer`, `FaceRenderer`, and `RememberCoverRenderer` each draw one
thing from one atlas and take their inputs as arguments.
`StageBackgroundPainter` draws the static background behind its own repaint
boundary, so the per-frame canvas never repaints it.

Proportions come from the reference game, measured on its 16:9 frames, and
live in `StageGeometry`, computed once per canvas size: the onion is 0.90 of
the screen height with its top at the edge; hairs, tweezers, and leaves are
sized from the body's sprite scale; hair roots lie on a measured ellipse arc
and point away from its centre, memoized per cue. Wider screens keep the
height-bound stage and show more background, which `StageBackgroundPainter`
fills by continuing its pattern.

Motion is kept in small, testable pieces, all in beats:

- `PincerEntrance` flies the tweezers in over the two beats before a
  response along a measured quadratic curve that ends on the first hair's tip
  and angle, so the travel along the beard carries straight on.
- `PincerSnap` is the snap on every tap, hair or no hair: the jaws shut and
  the tweezers jab in (`StageGeometry.pincerLungeDistance`), ease back, hold,
  and return, in step with the vegetable's own jerk.
- `CurlyHairShape` keeps the curly hair's original look as shares of the hair
  length, so it scales with the stage.
- `RememberCoverLayout` places the leaves and the hand where the reference
  puts them.

Per-sprite tables (`HairAtlasRegions`, `BodyAtlasLayouts`,
`BackgroundAtlasLayout`, …) sit together in `garden_sprite_regions.dart`, so a
replacement skin knows what to bring.

## State and listener ownership

`GameplayViewModel` deliberately does not extend `ChangeNotifier`. It exposes
two channels with different frequencies:

- `uiState` is a `ValueListenable<GameplayUiState>` for loading, READY/GO,
  pause, result, and typed failure transitions. Overlay widgets rebuild only
  when this coarse state changes.
- `frameRepaint` is a frame-only `Listenable`. `CustomPainter` consumes it
  directly, so a 60/120 Hz game frame does not rebuild the widget tree.

The painter reads `viewModel.stage` through `StageSceneView`; the overlay
reads only `uiState`, `hud`, and the outcome.

`PlayableStage` owns the one ticker and the lifecycle observation;
`GameplayScreen` owns the view model. All listeners are removed and all
native audio resources are disposed with the route.

The HUD has a third, low-frequency channel: `hud` is a
`ValueListenable<GameplayHudState>` that changes once per vegetable. The frame
loop compares one integer per frame and publishes only when the workspace
section changes. The counter's pop animation is a transform on a subtree that
is already laid out. The loading title card and its spinner leave the tree
once loading ends, so no overlay widget schedules frames during play. Other
screens own their own view models, so adding routes does not add listeners to
the gameplay frame loop.

## Rhythm timing model

A beat is musical chart space. Its wall-clock length is derived from the tempo
map: at 120 BPM one beat is 500 ms, while at 240 BPM it is 250 ms. A frame is
only one display refresh (for example about 16.67 ms at 60 Hz or 8.33 ms at
120 Hz). Gameplay rules and stage reactions are expressed in beats and
converted through `BeatTimeline`; they never count rendered frames.

The native SoLoud song head is authoritative. Pointer input reads that
position directly, adds the persisted user calibration offset, and passes the
result to `GameSession`. Calibration therefore changes judgement only; it
cannot shift music, hair growth, the pincer, or scheduled effects.

For smooth rendering, `GameplayClock` interpolates with a monotonic stopwatch.
Every eighth frame it compares its estimate with the native song head. Drift
under 24 ms is corrected gradually; larger discontinuities snap to audio. This
clock is visual only and cannot influence judgement. The native clock is read
only on those correction frames; input still performs one immediate native
read so judgement never waits for a rendered frame.

There is no timer per cue. The chart is compiled into an ordered native audio
schedule before playback. The frame loop does constant-size work: update one
clock, advance cue state, and repaint one canvas. `StageScene.moveTo` resolves
the beat and the sections on stage once per frame; everything the painter
reads afterwards is a field or plain arithmetic, with no tempo-map lookup.
Asset decode, chart parse, route construction, preference I/O, and audio
preparation all happen outside the active game loop. Miss expiry returns a
scalar signal instead of allocating a result list every frame, and
section-final cue lookup is precomputed.

Remember-cover eligibility is also compiled before playback. Each section is
split by its authored visual progress: a side is coverable only when it
contains at least three hairs. Empty and sparse sections are never covered,
and a full cover degrades to the only meaningful side when just one half
qualifies. The renderer performs a single map lookup and no hair counting
while playing.

## Count-in

`CountInPlan` (domain) derives READY/GO from the tempo map: one step is one
beat, doubled while it is shorter than the voice cue, and the count lands on
the beat after the (re)start point, so it follows the chart's audio offset
and resumes on the grid after a pause. The audio engine schedules both cues on
its native timeline relative to the song-start anchor; the READY/GO labels
only follow them on timers.

## Audio

`SoLoudMixerHost` owns the single native mixer. It is initialized once, with
the low-latency settings gameplay needs, and it is never torn down between
screens. `SoLoudRhythmAudioEngine` loads and frees only its level's sources,
which `SoLoudGameplaySounds` loads all-or-nothing and exposes by name.
`SoLoudUiAudio` implements the `UiAudio` port (provided through
`UiAudioScope`) for menu sounds and the menu loop. The loop fades out while a
level is on screen and stops completely, so it costs no decoding during play,
and it pauses while the app is in the background. Gameplay input never plays
UI sounds. READY/GO and the clear celebration go through the gameplay engine
port.

Audio stops never click: the pause menu and the end of a run fade the song
out (`pauseSong`/`stopSong` take a fade), while the position freezes at the
call so a resume picks up from there. Input sounds belong to the tap rather
than the run, so a pause right after a pluck does not cut its sound.

Each menu sound says what its button does: Play (`confirm`) rises and
resolves as a scene starts, `back` mirrors it, `levelPick` (a level tile)
asks a question, `tap` is a neutral strum, `denied` the one sour step.
`UiAudio.playStep(n)` plays rung `n` of a rising ladder (`UiSoundKit.steps`,
one tuned recording per scale degree, never a pitch-shifted copy) for a
button pressed through a sequence: the onboarding's Next climbs it, so fast
taps play a run, and Let's go finishes it. `ChunkyButton.soundStep` plays a
rung on press like any other button sound.

The game's own menu sounds are synthesized by `tool/sfx` (a sitar model, a
catalog of recipes, reproducible from seeds); see
[tooling.md](tooling.md).

## Onboarding

`OnboardingScreen` pages through `OnboardingStep` cards over a fixed sky:
only the card content slides, so no step change goes through black. On the
way to the level list it fades into that list's backdrop, and the router
shows the list without a transition of its own (`_ArrivesInPlace`), so the
replaced route never flashes the screen beneath. Cards draw `StagePreview`:
the real `GardenStage` at screen size, scaled into a sticker frame, over a
one-section chart it plays itself, with authored Remember covers for the Hard
and Mystery Leaves cards. `OnboardingStore` loads the completion flag behind
the splash so the menu can route synchronously.

## Shared stage art

`StageArt` (background, vegetable bodies, face atlas) is decoded once during
the splash and provided through `StageArtScope`. Menus paint
`VegetablePortrait`s from it with the same face renderer and body layouts as
the stage. The stage borrows it and decodes only its gameplay-only atlases,
so entering a level never decodes the shared images again, and leaving it
never releases them.

## Screen layout

Every screen frames its edge content with `ScreenFrame`
(`core/ui/widgets/screen_frame.dart`): each side is the larger of the safe
inset and one shared margin, so corner controls land on the same spot on
every screen. Content that scrolls under a side (the level row) opts out of
that side and rests at `ScreenFrame.insetsOf`. Secondary corner controls use
`ChunkyButton.compact`, icon controls `ChunkyButton.icon`; screens never set
their own edge padding. A test pins the corners across screens.

## Branding and skins

Nothing in `features` hardcodes the product name, franchise-flavored copy, or
third-party asset paths. `AppBrand` carries player-facing names and lines;
`GameSkin` names every sprite atlas and sound sample. The composition root
binds `defaultBrand` and `placeholderSkin`. A replacement skin has to keep the
atlas tables in `garden_sprite_regions.dart` or ship its own; moving those
tables into the skin is part of the release work.

## Chart ownership and validation

The archive owns tempo, section boundaries, cue timing, hold duration, section
completion-sound beats, and end position. `BeatTimeline` supports tempo
changes inside sections. JSON RIQ input is bounded and validated before
conversion. `RiqChartParser` picks the first `RiqChartFormat` that accepts the
archive (`CompactChartFormat`, `RemixExportFormat`, then `LegacyRiqFormat`),
so another editor's export is one more format class. The Remix export variant
reads `trackers.tempos`, `musicStartSec`, hair growth events, `cashier`
completion markers, and `special_endEntity`. Malformed or oversized input
becomes a typed level-load failure instead of partially starting a session.

`RhythmChart`, `RhythmSection`, and their collections are immutable
snapshots. The same snapshot feeds scheduling, judgement, and rendering,
preventing one subsystem from observing a modified chart.

## Naming

Dart files use `lower_snake_case.dart`; types use `UpperCamelCase`; members
and locals use `lowerCamelCase`; private declarations start with `_`. File and
class names therefore differ only in syntax: `gameplay_view_model.dart`
contains `GameplayViewModel`. Names say what a thing is in the game's own
words (vegetable, hair, tweezers, section, pattern, response), and code uses
the internal mechanic names (`Remember`, `RememberCover`) while players see
the brand's (`Mystery Leaves`).

## Tests

`test/` mirrors `lib/src`: a unit under `features/gameplay/application` is
tested under `test/features/gameplay/application`. Shared fakes for the ports
and chart builders live in `test/support`. Rendering is covered by painting
every hair, cover, and tweezers state offscreen with the real atlases, and by
pixel checks where placement matters. Proportions calibrated on the
reference game are pinned in tests against the measured values.

## Failure handling

Expected startup failures are represented by `GameplayFailure` subtypes and
shown as stable user-facing messages. Their original error and stack trace go
through `AppLogger`. Framework and platform-zone failures are also forwarded
to that port. Production crash reporting can replace the logger adapter in
the composition root without leaking a vendor SDK into features.
