#!/bin/bash
# Rebuilds assets/audio from the CC0 recordings listed in README.md. Only needed to change the sound:
# the results are in git. Needs ffmpeg and the network. Usage: tools/make-audio.sh
set -euo pipefail
cd "$(dirname "$0")/.."
SRC="${1:-.build/audio}"; OUT=assets/audio; mkdir -p "$SRC" "$OUT"
FF="ffmpeg -v error -y"

while read -r id url; do
  [ -s "$SRC/$id.mp3" ] || curl -fsSL -o "$SRC/$id.mp3" "https://cdn.freesound.org/previews/$url-hq.mp3"
done < tools/sounds.txt

# The bed: josefpres' loops share one 120 bpm grid and four bars of chords, so parts can be cut on the beat.
# A = guitar and bass, B and C = with drums, D = no drums. Times are film seconds.
$FF -i "$SRC/567487.mp3" -i "$SRC/572397.mp3" -i "$SRC/569377.mp3" -i "$SRC/572762.mp3" -filter_complex "
[0]atrim=0:1.5,asetpts=N/SR/TB,lowpass=f=420,lowpass=f=420,volume=1.5,afade=t=in:d=0.3,afade=t=out:st=1.42:d=0.08,adelay=2000:all=1[a];
[1]atrim=0:4,asetpts=N/SR/TB,adelay=4000:all=1[b];
[2]atrim=0:7,asetpts=N/SR/TB,volume=1.12,afade=t=out:st=6.97:d=0.03,adelay=8000:all=1[c];
[3]atrim=5:8,asetpts=N/SR/TB,lowpass=f=700,lowpass=f=900,volume=1.25,afade=t=in:d=0.03,afade=t=out:st=2.6:d=0.4,adelay=15000:all=1[d];
[2]atrim=0:4.02,asetpts=N/SR/TB,volume=2.3,afade=t=out:st=3.99:d=0.03,apad=pad_dur=2,aecho=0.9:0.5:250|500:0.28|0.14,adelay=18000:all=1[e];
[a][b][c][d][e]amix=inputs=5:normalize=0,highpass=f=35,apad,atrim=0:24,afade=t=out:st=23.6:d=0.4" -ar 48000 -b:a 192k "$OUT/bed.mp3"

# name, source, start, length, filters
cut() {
  $FF -ss "$3" -t "$4" -i "$SRC/$2.mp3" -af "${5:+$5,}aformat=channel_layouts=stereo,afade=t=out:st=$(awk "BEGIN{print $4-0.04}"):d=0.04" -ar 48000 "$SRC/$1.wav"
  local peak; peak=$(ffmpeg -hide_banner -i "$SRC/$1.wav" -af volumedetect -f null - 2>&1 | sed -n 's/.*max_volume: \(.*\) dB/\1/p')
  $FF -i "$SRC/$1.wav" -af "volume=$(awk "BEGIN{print -2-($peak)}")dB" -b:a 160k "$OUT/$1.mp3"
}
# The heartbeat is almost all under 60 Hz: drive it, so a phone plays its harmonics.
cut heart 22440 0 0.66 "volume=5dB,asoftclip=type=tanh,equalizer=f=140:t=q:w=1:g=9,lowpass=f=900"
cut splat-big 55234 0.01 1.1
cut splat-wet 271666 0.05 0.6
cut splat-short 515621 0 0.4
cut squish 411671 0.09 0.25
cut drip 166325 0.2 0.3
cut key-low 813210 0.075 0.3 "asetrate=48000*0.8,aresample=48000,highpass=f=60"
cut key-hard 378085 0.095 0.2
cut whoosh-1 585257 0.06 0.35 "highpass=f=120"
cut whoosh-2 585257 0.06 0.35 "highpass=f=120,asetrate=48000*1.12,aresample=48000"
cut whoosh-3 585257 0.06 0.35 "highpass=f=120,asetrate=48000*0.9,aresample=48000"
cut pop-1 733264 0 0.15
cut pop-2 733264 0 0.13 "asetrate=48000*1.12,aresample=48000"
cut pop-3 733264 0 0.12 "asetrate=48000*1.335,aresample=48000"
cut tick 534094 0.03 0.12
cut thud 879272 0 0.5
cut boom 882994 0.09 1.2 "equalizer=f=130:t=q:w=1:g=5"
cut pour 116396 0.42 0.95
cut drain 80932 0.9 2.5 "highpass=f=90"
cut glug 529300 1.1 0.6 "highpass=f=70"

# Typing: three key recordings in turn, about nine a second, no two gaps alike.
$FF -ss 0.005 -t 0.09 -i "$SRC/194799.mp3" -ss 0.005 -t 0.1 -i "$SRC/766640.mp3" -ss 0.1 -t 0.09 -i "$SRC/378085.mp3" -filter_complex "
[0]volume=0.5,asplit=3[a0][a1][a2];[1]volume=2.6,asplit=3[b0][b1][b2];[2]volume=0.35,asplit=2[c0][c1];
[a0]adelay=0:all=1[x0];[b0]adelay=118:all=1[x1];[c0]adelay=214:all=1[x2];[a1]adelay=338:all=1[x3];[b1]adelay=441:all=1[x4];[a2]adelay=560:all=1[x5];[c1]adelay=652:all=1[x6];[b2]adelay=770:all=1[x7];
[x0][x1][x2][x3][x4][x5][x6][x7]amix=inputs=8:normalize=0,aformat=channel_layouts=stereo" -ar 48000 -b:a 160k "$OUT/typing.mp3"
