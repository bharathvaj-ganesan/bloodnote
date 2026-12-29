# Shots of the app

`../tools/render-shots.sh <bloodnote executable>` fills this folder, then `../build.sh` puts what is here over the drawn stand-ins. Git ignores everything here but this file.

The steps of each shot are the app's own scripts in `src/demo/` (`write`, `math`, `variables`, `list`, `swipe`, `timer`, `themes`, and `wall` for a still of every theme). `src/script.blood` explains the words. Frames are drawn at `--scale 6`, six pixels to a point, 60 a second.

To replace one by hand, use a folder `<name>/` of numbered PNG frames or a video `<name>.mov` or `<name>.mp4`; stills are `theme-<file name in themes/>.png`. Frame 0 is the start of the shot. A shot that is too short holds its last frame, one that is too long is cut. Leave out desktop, shadow and pointer.

These moments must stay where they are, in seconds from frame 0, because sound and picture hit there:

| Shot | Length | Moments |
|---|---|---|
| `write` | 2.5 | typing starts at 0.8 |
| `math` | 2 | the result shows at 1.0 |
| `variables` | 3 | the key and all three results at 1.0 |
| `list` | 2 | clicks at 0.5, 1.0 and 1.5; the places are also in `BOXES` in `compositions/list.html`, divided by 1.105 |
| `swipe` | 2 | the page is halfway at 0.5, 1.0 and 1.5 |
| `timer` | 3 | 01:00 until 0.375, 00:00 at 2.75. A minute in real time (over 20 s) becomes the time lapse in the build |
| `themes` | 2 | Oxblood, Venous from 0.5 to 0.93, Oxblood |
