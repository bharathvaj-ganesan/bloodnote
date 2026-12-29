# The Bloodnote film

24 seconds, 1920 x 1080 at 60 fps, made with [HyperFrames](https://github.com/heygen-com/hyperframes) 0.10.81: HTML that is rendered frame by frame.

The app in it is the real one: Bloodnote draws its own window to numbered pictures, and the film draws only the ground, the shadow and the pointer around them. Those pictures are too big for git, so make them first, with a built app and its scripts in `../src/demo/`:

```sh
tools/render-shots.sh path/to/bloodnote
./build.sh
```

This writes `../docs/media/film.mp4` and `../docs/media/film.jpg`, and a sheet with a frame of every half second in `.build/sheet.png`. Without the pictures the app is drawn in HTML instead, which is good enough for trying out timing but not for publishing. The build needs Node 22.19 or later, ffmpeg and, the first time, the network: HyperFrames and its Chrome go into their own caches, and the page loads GSAP from jsDelivr. Telemetry is switched off in the script. `CRF=23 ./build.sh` makes a smaller file, `POSTER=22.9 ./build.sh` takes another second for the still.

To look at it while editing: `npx hyperframes@0.10.81 preview` in this folder.

## What is where

| | |
|---|---|
| `index.html` | the order and length of the scenes, and every sound |
| `compositions/*.html` | one scene each: the drawn stand-in's note text and theme, and times as beats in `data-at`, `data-type`, `data-pop`, `data-tick` |
| `compositions/flow.html` | the liquid that joins one scene to the next |
| `assets/app.css`, `assets/themes.css` | the app's window; the themes, copied from `themes/*.json` |
| `assets/film.js`, `assets/blood.js` | typing, results, ticks and captions; the liquid (one WebGL shader) |
| `SPEC.md`, `STORYLINES.md`, `REVIEW.md` | the shot plan, the two films not made, what was checked |

A beat is half a second (120 bpm), so a scene that starts on beat 12 starts at 6 s.

## Sources

Brand files are copies of `assets/icon.svg` and `assets/wordmark.svg`. The icon is inlined in `compositions/end.html` so that its drop can move.

Fonts, both cut down to the characters used: Bricolage Grotesque ExtraBold, SIL OFL 1.1 (`assets/fonts/Bricolage-OFL.txt`); DejaVu Sans Mono (`assets/fonts/DejaVu-LICENSE.txt`), a free relative of Menlo.

GSAP 3.15 is loaded, not included, under its [standard licence](https://gsap.com/standard-license).

All sound is CC0 (public domain) from Freesound, cut and mixed by `tools/make-audio.sh`:

| Used for | Recording |
|---|---|
| music | josefpres, Disco funk loops 001: [567487](https://freesound.org/people/josefpres/sounds/567487), [569377](https://freesound.org/people/josefpres/sounds/569377), [572397](https://freesound.org/people/josefpres/sounds/572397), [572762](https://freesound.org/people/josefpres/sounds/572762) |
| heartbeat | [Lunardrive 22440](https://freesound.org/people/Lunardrive/sounds/22440) |
| splats | [SlykMrByches 55234](https://freesound.org/people/SlykMrByches/sounds/55234), [HonorHunter 271666](https://freesound.org/people/HonorHunter/sounds/271666), [mrickey13 515621](https://freesound.org/people/mrickey13/sounds/515621), [deoking 411671](https://freesound.org/people/deoking/sounds/411671) |
| drip, pour, drain | [166325](https://freesound.org/people/deleted_user_2104797/sounds/166325), [shakala1 116396](https://freesound.org/people/shakala1/sounds/116396), [nigelcoop 80932](https://freesound.org/people/nigelcoop/sounds/80932), [brittmosel 529300](https://freesound.org/people/brittmosel/sounds/529300) |
| keys and typing | [Capt.Jack 813210](https://freesound.org/people/Capt.Jack/sounds/813210), [bigmonmulgrew 378085](https://freesound.org/people/bigmonmulgrew/sounds/378085), [jim-ph 194799](https://freesound.org/people/jim-ph/sounds/194799), [StavSounds 766640](https://freesound.org/people/StavSounds/sounds/766640) |
| whoosh, pop, tick | [lesaucisson 585257](https://freesound.org/people/lesaucisson/sounds/585257), [arttim 733264](https://freesound.org/people/arttim/sounds/733264), [pbimal 534094](https://freesound.org/people/pbimal/sounds/534094) |
| low hits | [Qvantor 879272](https://freesound.org/people/Qvantor/sounds/879272), [Ontrar-dd 882994](https://freesound.org/people/Ontrar-dd/sounds/882994) |
