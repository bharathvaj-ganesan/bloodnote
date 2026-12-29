# One minute to midnight

```text
GOAL:    the viewer wants to press Option+A the next time something crosses their mind
OUTPUT:  HyperFrames 0.10.81, 1920 x 1080, 60 fps
TIME:    24 s = 1440 frames = 12 bars; 120 bpm, 30 frames a beat (b0-b48 below)
LOOK:    grounds, flat: bone #FBF4EF, red #D3122B, clot #5A1620, rose #F5C9C6, ember #FF8A5C
         ink #160B0C; result orange only inside the app and as the ground of the themes wall
         display: Bricolage Grotesque 800, 150-330 px, -3% tracking (the wordmark's own face)
         app: the card at 295 x 337.5 pt, zoomed 2.4-6.1x (text at least 55 px wherever a note is meant to be read), Menlo-like mono (DejaVu Sans Mono)
         themes: colours from themes/*.json, unchanged
         liquid: signed-distance blobs, flat fill, 4-8 px glint towards the upper left, 28% darker lower-right rim
OBJECTS: drop (pointed top, round belly, thread to the top edge until it lets go); keycaps with a 52 px side;
         the note card; the clock's digits; the real icon and wordmark files
MOTION:  words stamp in from 1.35x in 0.28 s expo.out, then stand still
         cards fall with gravity (power2.in) and swing out at damping ~0.4
         liquid accelerates (u^2); camera pulls 0.5-0.6 s power4.inOut
SHOTS:
 0-120    b0-4    hook     drop swells on the heartbeat, falls b2.6-3.5; "Got a thought?"; flood of red
 120-215  b4-7.2  keys     Option rises and goes down b6, A goes down b7; the red runs out of the frame with them
 210-360  b7-12   write    the card lands b8; "Write it down." on b8, 8.5, 9; two lines typed; drip curtain
 360-480  b12-16  math     "Do the math."; typed line; 48.00 lands b14; splat of clot from the corner
 480-660  b16-22  vars     "Change one."; one key makes 4 guests 40 on b18 and all three results change with it, the hardest hit so far; "The rest follows."
 660-780  b22-26  list     "Tick / it / off." the pointer clicks three boxes on b23, 24, 25
 780-900  b26-30  swipe    pull back from the same card; swipes back through older notes on b27, 28, 29, the ground swipes with them
 900-1080 b30-36  timer    the frame is the bag: full of red at 60, empty at 00 on b35.5; "Let it drain."
 1080-1200 b36-40 themes   one card and "What's your type?", new theme on b37, pull back to all 14 from b37.75
 1200-1440 b40-48 end      the red shrinks into the icon tile b40-41, a drop lands in it b42, the name is typed,
                           "Written in Blood." b43.5, the address b44; everything still from b44.5
BANNED:  Inter, glow, particles as decoration, three cards in a row, a docked logo, drifting titles,
         made-up numbers, windows floating small on an empty ground, every scene entering the same way
QA:      every half second as a sheet; phone sheet at 360 px; f0 not empty; captions held 0.5 s + 0.3 s a word
```

Numbers on screen are sums the note itself does (3 x 14 + 6 = 48; 4 or 40 guests x 2 slices / 8 x $14). None is a claim about the app.
