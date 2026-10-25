# Sound credits

Every file in this folder is original, public domain (CC0 1.0), or under the
Pixabay Content License (free for use in apps, no attribution required).
Attribution is not required, but the authors are credited here.

The menu interface sounds are original. `confirm` (Play), `back`,
`level_start`, `resume`, and `exit_to_levels` are sitar phrases in the menu music's key, synthesized by
`tool/sfx/synth_sitar.py`; `tap`, `denied`, and `result_line` are
synthesized by `tool/sfx/synth_ui_sounds.py` as one family (one timbre, C major, instant
attack, 2–6 kHz body; errors low-mid), played on press with slight runtime
pitch and volume variation:

```sh
python3 tool/sfx/synth_ui_sounds.py build/sfx   # needs numpy
ffmpeg -i build/sfx/tap.wav assets/sfx/ui/tap.flac   # per file
```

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
