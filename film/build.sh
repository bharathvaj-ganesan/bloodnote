#!/bin/bash
# Renders the film: ./build.sh  ->  ../docs/media/film.mp4 and film.jpg
# Needs Node 22.19+, ffmpeg and the network the first time (HyperFrames and its Chrome are fetched into their caches).
set -euo pipefail
cd "$(dirname "$0")"
export HYPERFRAMES_NO_TELEMETRY=1 DO_NOT_TRACK=1 HYPERFRAMES_NO_UPDATE_CHECK=1
VERSION=0.10.81 MEDIA=../docs/media WORK=.build
OUT="$PWD/$WORK"; P="$OUT/project"

# Work on a copy, so recordings in shots/ never touch the scenes.
rm -rf "$P"; mkdir -p "$P" "$MEDIA"
cp -R index.html hyperframes.json compositions assets "$P/"
node tools/use-shots.mjs "$P" shots
ls shots/write >/dev/null 2>&1 || echo "NOTE: no frames in shots/, so the app is drawn. Run tools/render-shots.sh first for the real film."
(cd / && npx --yes "hyperframes@$VERSION" render "$P" --output "$OUT/raw.mp4" --fps 60 --crf "${CRF:-19}")

# One gain to -14 LUFS and a limiter at -1.5 dB; the picture is copied unless it would pass 9.5 MB.
lufs() { ffmpeg -hide_banner -nostats -i "$1" -af ebur128=peak=true -f null - 2>&1 | awk '/^ +I:/{i=$2} /Peak:/{p=$2} END{print i, p}'; }
LIMIT="alimiter=limit=0.82:attack=2:release=60:level=false"
read -r I _ < <(lufs "$OUT/raw.mp4")
GAIN=$(awk "BEGIN{print -14-($I)}")
for _ in 1 2 3; do # the limiter takes a little back: correct for it
  ffmpeg -v error -y -i "$OUT/raw.mp4" -vn -af "volume=${GAIN}dB,$LIMIT" -ar 48000 "$OUT/mix.wav"
  read -r I _ < <(lufs "$OUT/mix.wav")
  GAIN=$(awk "BEGIN{print $GAIN-14-($I)}")
done
VIDEO=(-c:v copy)
if [ "$(stat -f %z "$OUT/raw.mp4" 2>/dev/null || stat -c %s "$OUT/raw.mp4")" -gt 9500000 ]; then
  VIDEO=(-c:v libx264 -preset slow -crf 20 -maxrate 6M -bufsize 6M -pix_fmt yuv420p -color_primaries bt709 -color_trc bt709 -colorspace bt709)
fi
ffmpeg -v error -y -i "$OUT/raw.mp4" -i "$OUT/mix.wav" -map 0:v -map 1:a "${VIDEO[@]}" -c:a aac -b:a 192k -movflags +faststart "$MEDIA/film.mp4"
ffmpeg -v error -y -ss "${POSTER:-16.35}" -i "$MEDIA/film.mp4" -frames:v 1 -vf "scale=in_color_matrix=bt709:out_color_matrix=bt601:out_range=full,format=yuvj444p" -q:v 3 "$MEDIA/film.jpg"

# A frame every half second, for review.
ffmpeg -v error -y -i "$MEDIA/film.mp4" -vf "fps=2:start_time=0,scale=480:-1,tile=6x8" -frames:v 1 "$OUT/sheet.png"
echo "loudness and peak: $(lufs "$MEDIA/film.mp4")"
ls -l "$MEDIA/film.mp4" "$MEDIA/film.jpg" "$OUT/sheet.png"
