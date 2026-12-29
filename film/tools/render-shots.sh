#!/bin/bash
# Lets the app draw its shots into shots/: tools/render-shots.sh <bloodnote executable> [folder of scripts]
# The scripts are the app's own, src/demo/ in this repository. Then run ./build.sh.
set -euo pipefail
cd "$(dirname "$0")/.."
APP=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
SCRIPTS=$(cd "${2:-../src/demo}" && pwd)
THEMES=$(cd "$SCRIPTS/../../themes" && pwd)
for name in write math variables list swipe timer themes; do
  rm -rf "shots/$name"; mkdir "shots/$name"
  # The window's size as a flag too: with the step alone the timer's dots are laid out for the usual height.
  size=$(awk '$1=="window"{print $2"x"$3; exit}' "$SCRIPTS/$name.txt")
  "$APP" --render-demo "$SCRIPTS/$name.txt" --window "$size" --out "shots/$name" --fps 60 --scale 6 --themes "$THEMES" </dev/null
done
rm -f shots/theme-*.png
(cd shots && "$APP" --headless --scale 4 --data-dir "$(mktemp -d)" --themes "$THEMES" --script "$SCRIPTS/wall.txt" </dev/null)
ls shots | grep -c '^theme-'
