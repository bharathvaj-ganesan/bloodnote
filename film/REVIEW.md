# Review, 30 December 2026

Storyline: "One minute to midnight" from `STORYLINES.md`. Not made: "The scribbled hand" (a day written on skin until one card takes it all; needs filmed hands) and "Type O" (one giant word that keeps re-setting itself; hides the product).

## Calls made

- Captions keep their full stops. The skill advises against them, but the short sentence is the joke, and the brief asked for that voice.
- Music is four versions of one CC0 loop, cut on a 120 bpm grid, since the HyperFrames catalogue needs a sign-in. The skill advises against writing music in code, so none was.
- The liquid, the typing and the timer had no match in the registry (`catalog --query "liquid drip transition"`), so they are written here.
- `write`, `swipe` and `timer` use small windows and larger text so the notes can be read on a phone. The app can do both.

## Measured

- `check`: ok, no errors. `lint`: 0 errors, 0 warnings.
- 1440 frames, 24.000 s, 1920 x 1080, 60 fps, H.264 yuv420p, index before the picture data, 9.1 MB.
- -14.1 LUFS, highest true peak -1.3 dBTP, loudness range 2.7 LU. Every hit that was checked lands 0 to 10 ms after its picture, and the drip into the icon 45 ms before its splat.
- The sums in the notes, against the engine's own demo program: 48.00, 80.00, 10.00 and 140.00.
- Flashes: at most three large light-dark changes in any second, one and a half flashes; the WCAG limit is three.
- All seven shots and 14 stills are frames the app drew itself, with the engine connected. The stand-ins are covered in every one.

## Looked at

A frame every half second, five frames across each cut, and the phone sheet at 360 px. Fixed on the way: a splat that covered the result too soon, captions with uneven gaps, "Tick it off." finishing too late to read, a tilted flood that read as a wedge, heartbeats far louder than the music.

## Not checked

Nobody has heard the sound: it was measured. The film was seen as frames, not at speed.

## Warnings kept

- `line_unread`: lines inside the app that the viewer has already read in an earlier shot (the swipe and the themes), or that change on purpose (a ticked item). Every caption passes.
- `text_below_floor`: the wall of themes, which is there for its colours.

## Weakest shot

`themes`: the note on the card is still small on a phone. The shot is about colour, so the caption carries it.
