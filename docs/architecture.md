# Architecture

The game keeps deterministic rules separate from Flutter and audio plugins.

## Layers

- `application/ports`: interfaces used by orchestration. A future file picker or
  downloaded custom level can replace the bundled source without changing the
  controller or domain.
- `bootstrap`: the single composition root that binds production chart/audio
  adapters and injects a controller factory into the widget tree.
- `domain/rhythm`: immutable chart and piecewise tempo timeline.
- `domain/game`: tap judgement, cue lifecycle, score, and timing windows.
- `data/riq`: direct parsing of packed Megamix `C00.bin` Tickflow/tempo data,
  plus conversion of Heaven Studio RIQ JSON into the same domain chart.
- `services/audio`: immutable cue manifest and one native mixer/clock for music
  and preloaded SFX.
- `presentation/game`: one frame ticker and gameplay orchestration. Widgets,
  decoded-asset ownership, overlays, and the custom painter are separate
  components. Presentation imports no concrete chart/audio adapters.

Controller state is externally read-only. Rendering receives a
`GameSessionView`, while all judgement and lifecycle mutations stay inside the
controller and `GameSession` aggregate. Chart and section constructors make
defensive unmodifiable copies of their collections so parsing, audio
scheduling, and rendering always observe the same level snapshot.

## Runtime invariants

There is no timer per cue and no delayed callback used for gameplay. The screen
owns one Flutter ticker for visuals only. Each frame derives beat position from
a monotonic clock and applies a small correction from the native song head.
Pointer-down events read that native head directly, so a delayed Flutter frame
cannot alter judgement.

The ticker runs only during the `playing` phase. Loading, count-in, pause,
results, and errors leave the frame scheduler idle. The overlay listens to a
small phase/count-in/error signature, while the stage repaints directly through
`CustomPainter`; per-frame controller notifications therefore do not rebuild
the overlay widget tree.

The archive owns the complete tempo map; the engine has no fallback BPM. Tempo
changes may occur at any beat, including inside a section. `BeatTimeline`
integrates each tempo segment when converting in either direction, so event
positions, animation, judgement, and tick lengths all follow the authored map.
For Megamix levels, the loader reads `C00.bin` itself, locates its packed game
and tempo pointers, finds the real music-play operation, and rebases every
Tickflow event against that operation. A JSON timing offset is never consulted.

The chart owns its smallest rhythmic grid as `tickBeats`. The parser reads it
when supplied and otherwise infers it from section-local cue offsets. During
preload, all audio assets are decoded once. The chart is compiled into one
ordered audio manifest. SoLoud receives each upcoming event ahead of time as an
absolute timestamp on the same native clock as the song, with a sample-accurate
one-tick stop. Normal levels are scheduled completely before playback, so no
audio timer runs during gameplay. An oversized-chart fallback uses a lightweight
rolling horizon without creating one native voice for the entire level. No
seek, decode, timer, or SFX launch happens in the Flutter frame loop.

The parser copies every hair event from a `simple interval` into a target event
offset by the interval's length. A long hair starts on pointer-down and is
completed by the rhythm clock two authored ticks later if the pointer remains
held; pointer-up before that point records a miss. The pincer freezes visually
during the hold's travel axis while pulling radially outward for two ticks,
then catches up over one authored tick without pausing or modifying the rhythm
clock.

If a frame stalls across several events, gameplay state advances through every
crossed cue while audio continues independently on its native schedule. Pause
cancels future voices; resume creates a fresh song anchor and reschedules only
the not-yet-crossed part of the manifest.

The current packed chart does not author Remember-cover commands. A sparse
fallback sequence is therefore generated once at the start of each run, never
inside the frame loop. It leaves the opening sections visible, separates every
covered section by one to three clear sections, and alternates full two-leaf
covers with partial left/right covers. The entrance is measured in beat-space
and finishes exactly at the section's response phase.
