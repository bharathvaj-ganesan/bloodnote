# 0023: The app draws its own films

- Status: accepted
- Date: 2026-12-30
- Decided by: the person and the project's coordinator (the app renders its own frames); the app's author (how)

## Context

The film, the README's picture and comparisons with the reference need pictures of the app. They should come out the same every time. The film also needs sharper frames than a screen has, and a minute of the timer in under three seconds.

## Decision

`--render-demo FILE --out DIR` runs the real state, view and `ui` renderer without a window. A script types, clicks and swipes. A clock of its own moves one frame at a time, and only once the window shows everything done so far. `--scale` sets the pixels to a point; note text and shapes are drawn at that size, not enlarged. Notes come from the script or `--demo`, never from the person's own unless `--data-dir` names them.

## Options considered

- **Recording the screen.** Tied to the display's resolution and speed, and no two takes are alike.
- **A separate drawing of the interface for the film.** It would show an app that doesn't exist.

## Consequences

- No screen recording is needed, and the same script gives the same frames on any Mac with the same fonts, however slow.
- Shadow, rounded corners, translucency and the pointer are the system's and aren't in the pictures.
- `ui`'s own fades, of the bars and the small notices, run on the real clock and look too fast or slow in a film.
- The flags are part of the shipped program.
