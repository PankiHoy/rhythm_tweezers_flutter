#!/bin/bash
# Imports replacement sounds into the skin's asset paths.
#
# Put files named after their role (any format ffmpeg reads: wav, ogg, mp3,
# flac, m4a, ...) into one folder and run:
#
#   tool/sfx/import_sounds.sh path/to/folder
#
# Each file found is converted to 44.1 kHz 16-bit FLAC at the path the skin
# already references, so no code changes are needed. Roles without a file
# keep their current sound.
set -euo pipefail

src="${1:?usage: tool/sfx/import_sounds.sh <folder>}"
root="$(cd "$(dirname "$0")/../.." && pwd)"
command -v ffmpeg >/dev/null || { echo "ffmpeg is required" >&2; exit 1; }

# role -> target inside assets/sfx
roles=(
  "tap:ui/tap.flac"
  "back:ui/back.flac"
  "denied:ui/denied.flac"
  "confirm:ui/confirm.flac"
  "level_start:ui/level_start.flac"
  "resume:ui/resume.flac"
  "exit_to_levels:ui/exit_to_levels.flac"
  "result_line:ui/result_line.flac"
  "rank_try_again:ui/rank_try_again.flac"
  "rank_ok:ui/rank_ok.flac"
  "rank_superb:ui/rank_superb.flac"
  "rank_perfect:ui/rank_perfect.flac"
  "level_pick:ui/level_pick.flac"
  "step_1:ui/step_1.flac"
  "step_2:ui/step_2.flac"
  "step_3:ui/step_3.flac"
  "step_4:ui/step_4.flac"
  "step_5:ui/step_5.flac"
  "step_6:ui/step_6.flac"
  "step_7:ui/step_7.flac"
  "step_8:ui/step_8.flac"
  "ready:gameplay/ready.flac"
  "go:gameplay/go.flac"
  "cleared_fanfare:gameplay/cleared_fanfare.flac"
  "cheer:gameplay/cheer.flac"
  "menu_music:music/menu_loop.flac"
)

# Turns any track into a gapless loop: leading/trailing silence is trimmed,
# then the last $fade seconds are cross-faded into the first ones, so the
# end of the file flows straight into its start. Loudness is matched to the
# rest of the set (-18 LUFS keeps music under the UI sounds).
make_seamless_loop() {
  local in="$1" out="$2" fade=1.5
  local tmp
  tmp="$(mktemp -t loop).wav"
  ffmpeg -v error -y -i "$in" -ar 44100 -ac 2 \
    -af "silenceremove=start_periods=1:start_threshold=-50dB,areverse,silenceremove=start_periods=1:start_threshold=-50dB,areverse,loudnorm=I=-18:TP=-2" \
    "$tmp"
  local duration
  duration="$(ffprobe -v quiet -show_entries format=duration -of csv=p=0 "$tmp")"
  local tail_start
  tail_start="$(awk -v d="$duration" -v f="$fade" 'BEGIN { print d - f }')"
  ffmpeg -v error -y -i "$tmp" -filter_complex "
    [0]atrim=0:$fade,asetpts=PTS-STARTPTS,afade=t=in:d=$fade[head];
    [0]atrim=$tail_start,asetpts=PTS-STARTPTS,afade=t=out:d=$fade[tail];
    [head][tail]amix=inputs=2:normalize=0[joint];
    [0]atrim=$fade:$tail_start,asetpts=PTS-STARTPTS[body];
    [joint][body]concat=n=2:v=0:a=1[out]" \
    -map "[out]" -sample_fmt s16 "$out"
  rm -f "$tmp"
}

imported=0
for entry in "${roles[@]}"; do
  role="${entry%%:*}"
  target="$root/assets/sfx/${entry#*:}"
  match="$(find "$src" -maxdepth 1 -type f -iname "$role.*" | head -n 1)"
  [ -z "$match" ] && continue
  if [ "$role" = "menu_music" ]; then
    make_seamless_loop "$match" "$target"
  else
    ffmpeg -v error -y -i "$match" -ar 44100 -sample_fmt s16 "$target"
  fi
  echo "✓ $role  <-  $(basename "$match")"
  imported=$((imported + 1))
done

echo "$imported sound(s) imported. Rebuild the app to hear them."
