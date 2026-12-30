#!/usr/bin/env bash
# Makes the fonts in this folder from a release of JetBrains Mono: the cut without ligatures, only
# the characters of European languages and common symbols, no hints (macOS ignores them). macOS
# fills in everything else, such as Japanese and emoji. Needs curl, unzip and uv.
set -euo pipefail
cd "$(dirname "$0")"

version=2.304
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
curl -fsSL -o "$work/font.zip" "https://github.com/JetBrains/JetBrainsMono/releases/download/v$version/JetBrainsMono-$version.zip"
unzip -q "$work/font.zip" -d "$work"

# Latin, accents, Greek, Cyrillic, Vietnamese; then punctuation, currencies, arrows, maths and shapes.
letters=20-7E,A0-17F,18F,192,1A0-1A1,1AF-1B0,218-21B,2C6-2DD,300-304,306-30C,323,37E-3CE,400-45F,490-491,1E80-1E85,1E9E,1EA0-1EF9
symbols=2010-2015,2018-2022,2026,2030,2032-2033,2039-203A,2044,2070-208E,20A0-20BF,2116,2122,2126,212E,2150-215E,2190-2195,21B5
symbols+=,2202,2205-2206,220F,2211-2212,2215,2219-221A,221E,222B,2248,2260,2264-2265,25A0-25CF,2610-2611,2713,2717,FB01-FB02
for face in Regular Bold Italic BoldItalic; do
  uvx --from fonttools==4.60.1 pyftsubset "$work/fonts/ttf/JetBrainsMonoNL-$face.ttf" --unicodes="$letters,$symbols" \
    --layout-features=ccmp,locl,mark,mkmk --no-hinting --name-IDs='*' --notdef-outline --output-file="JetBrainsMonoNL-$face.ttf"
done
cp "$work/OFL.txt" OFL.txt
