# Sound credits

Every file in this folder is original, public domain (CC0 1.0), or under the
Pixabay Content License (free for use in apps, no attribution required).
Attribution is not required, but the authors are credited here.

The menu interface sounds are original: a synthesized sitar in the menu
music's key. `confirm` (Play), `back`, `level_start`, `resume`, and
`exit_to_levels` are phrases; `tap`, `denied`, `result_line`, and
`level_pick` are short plucks and strums; `step_1`–`step_8` are the rungs of
the onboarding's rising run. All are made by `tool/sfx` from the recipes in
`tool/sfx/synth/catalog.py`, reproducibly, and installed with:

```sh
tool/setup.sh
tool/.venv/bin/python tool/sfx/synth_sounds.py install --all
```

See [tool/sfx/README.md](../../tool/sfx/README.md).

| File | Source | Author |
| --- | --- | --- |
| `ui/rank_try_again.flac` | Music Jingles — `jingles_PIZZI01` | [Kenney](https://kenney.nl/assets/music-jingles) |
| `ui/rank_ok.flac` | Music Jingles — `jingles_PIZZI13` | Kenney |
| `ui/rank_superb.flac` | Music Jingles — `jingles_PIZZI15` | Kenney |
| `ui/rank_perfect.flac` | Music Jingles — `jingles_STEEL02` | Kenney |
| `gameplay/cleared_fanfare.flac` | Music Jingles — `jingles_PIZZI02` | Kenney |
| `gameplay/ready.flac` | Voiceover Pack — female `ready` | [Kenney](https://kenney.nl/assets/voiceover-pack) |
| `gameplay/go.flac` | Voiceover Pack — female `go` | Kenney |
| `gameplay/cheer.flac` | Shouts and Applauses of Teens #1 (trimmed) | [DenisChardonnet / BigSoundBank](https://bigsoundbank.com/shouts-and-applauses-of-teens-1-s0236.html) |
| `music/menu_loop.flac` | Indian music with sitar, tanpura and sarangi (looped) | [ShidenBeatsMusic / Pixabay](https://pixabay.com/music/india-indian-music-with-sitar-tanpura-and-sarangi-74577/) — Pixabay Content License |

Files were converted to FLAC; jingles and the cheer were loudness-normalized.
