# Roadmap

## Product direction

Rhythm Tweezers is a level-based rhythm game built on one mechanic, plucking
hairs in the rhythm they grew, made deep rather than wide: levels grouped into
districts on a map, a boss remix closing each district, stars that open the
way forward, mastery that rewards playing again, an endless mode, and
cosmetics earned by playing.

Every level is a self-contained pair of music and Remix chart data, so new
levels can be imported or generated in the same package format.

The working name and the placeholder art, sound, and music stay until the core
game is finished; replacing them is the first step of the App Store release.
Levels are designed by hand for now; generating and importing them come after
release.

## Done

- **Core gameplay:** short and curly hairs judged against the audio clock,
  section reactions, pause, count-in, "Cleared!" celebration, and judge-style
  results with Try Again / OK / Superb / Perfect ranks.
- **App shell:** splash, title menu, level select with unlock rules and a
  mode picker, iris-wipe transitions, per-mode progress that persists.
- **Modes:** Normal, and Hard (tighter windows and Mystery Leaves), opening
  per level after a Perfect on Normal.
- **Onboarding:** illustrated cards with live stage previews, shown once to
  new players and replayable from "How to play".
- **Presentation:** stage proportions, beard, tweezers flight, and leaves
  calibrated on the reference game; the tweezers snap and jab on every tap;
  sitar menu sounds that match what each button does (a rising run while
  paging the onboarding), menu loop, and music fades; one screen frame so
  corner buttons never jump.

## Next version: stars and mastery

### Stars

Stars replace "Perfect to unlock" as the way forward; a Perfect stays the top
achievement on every level.

- Each level awards stars per mode: OK 1, Superb 2, Perfect 3, on Normal and
  again on Hard. Only the best result per mode counts.
- Levels open on a **star total** rather than a Perfect on one specific level
  (and later districts and bosses, the same way). Hard still opens per level
  after a Perfect on Normal.
- The total is shown on the level select and on the results screen when it
  grows.
- Stars count in on the results screen one by one, each on the next rung of
  the step ladder (`UiAudio.playStep`), so a three-star result climbs three
  notes.
- Turn off the playtest switch (`AppComposition.unlockPolicy`) once the star
  rules are in.

### Mastery

Rewards replaying a level after it is cleared.

- Per level and mode, record how far taps land from the beat on average (in
  milliseconds) and how steady they are.
- Show both on the results screen and with the level's best result; mark a
  new best mastery as well as a new best score.

### First-play guide

After the onboarding's "Let's go!", the game walks a new player into their
first level, the way games usually do: no reading, just one obvious thing to
press at each step.

- On the level list, everything but Level 1 dims and a hand taps at the
  Level 1 tile in time with the menu music.
- In the mode picker, the same hand shows Normal; Hard and the close
  button stay quiet.
- The guide shows only until the first level is started, is skipped for
  returning players, and never blocks: tapping anywhere else still works.
- It remembers that it ran with the onboarding's "seen" flag, and a replay
  from "How to play" does not show it again.

## Then: levels, bosses, and the map

### Levels and bosses

Designed together, by hand: the levels are written first, and each group's
boss is designed alongside them.

- Levels grouped into districts of four or five, ordered by difficulty;
  the reserved catalog slots are filled with them.
- A boss remix closes every district: one long level that mixes the patterns,
  curly hairs, and Mystery Leaves of the district's levels, in the style of
  the reference series' remixes. It opens on the district's star total, opens
  the next district when cleared, and has Normal and Hard like any level.

### District map

Right after the levels exist; it replaces the five-slot level grid.

- Districts (streets) laid out on a scrollable map, each with its levels and
  its boss at the end.
- Locked districts show the star total they need; opened ones show stars
  earned out of the stars available.
- The mode picker opens from a level on the map as it does from the grid
  today.

### Endless salon

After the levels, since it draws on them.

- Customers arrive one after another with patterns drawn from the levels
  already played, the tempo rising as the shift goes on.
- Three missed vegetables end the shift; the result is the number of
  customers served, kept as a personal best.
- Opens after the first boss.

## Closer to release

### Cosmetics

Earned by playing, never bought, for now.

- **Tweezers skins:** colours and styles of the tweezers.
- **Head accessories for the vegetables:** hats, rings, earrings, and the
  like, worn by every customer or picked per vegetable.
- Unlocked by stars, Perfects, bosses, mastery, and endless-salon records;
  chosen in a wardrobe screen reached from the menu.
- Accessories are drawn as part of the skin, anchored to the body sprites like
  the face, so a replacement skin brings its own.

## App Store release

Starts once version 1 is complete.

- **Own identity:** a new name and copy (`default_brand.dart`), and original or
  licensed sprites, sounds, and music in place of the placeholder skin; the
  atlas region tables move into the skin.
- Store listing, screenshots, privacy details, and the release checklist in
  [release_checklist.md](release_checklist.md).

## After release

- **Daily customer:** the same generated remix for every player each day.
- **Leaderboards:** Game Center boards for the daily customer, the endless
  salon, and mastery.
- **Level authoring pipeline:** generate new levels in the same Remix package
  format, keeping music and chart data as a validated pair, with
  fixture/golden checks so a generated level cannot silently lose tempo,
  section, long-hair, or completion-cue information.
- **Importing levels:** add a music + Remix JSON pair from the phone,
  validated before it becomes selectable, on the established pair contract
  (`level/music.<extension>` + `level/remix.json`), with parsing, audio
  offset, section cues, long-hair timing, and completion sounds data-driven.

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
