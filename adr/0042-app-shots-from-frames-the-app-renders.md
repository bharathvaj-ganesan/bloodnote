# 0042: App shots come from frames the app renders, over drawn stand-ins

- Status: accepted
- Date: 2026-12-30
- Decided by: the project's owner (frames the app renders); the film's author (stand-ins that are covered at build time)

## Context

The film should show the real app, but it was made while the app was still being written. Its shots must also be easy to repeat whenever the app changes, by anyone, on any Mac.

## Decision

Each app shot is first drawn in HTML from the shared colours and measurements. The app later renders its own card to numbered PNG frames at 60 fps, large enough for close-ups. The build copies the project, covers each drawn card with the frames found in `film/shots/`, and leaves the scene files alone. The film draws everything around the card: ground, shadow and pointer. The steps of every shot are scripts the app plays, in `src/demo/`. All shots were replaced this way before 0.1.0.

## Options considered

- **Screen recording.** The most direct proof of the real app, but it needs a permission, a tidy desktop and a steady hand, and no two takes are alike.
- **Wait for the app.** No stand-ins to throw away, but the film's timing would have been tried last.
- **Keep the drawn app.** Sharp and finished, but a launch film should not show an imitation.

## Consequences

- The film needs no screen recording and can be rebuilt anywhere.
- Shots can be replaced one at a time, and text, timing and sound could be settled early.
- The frames are not in git, so a build without them quietly falls back to drawings; it prints a note, and such a build must not be published.
- Some shots use a small window and large text, so that a note reads on a phone. That is the real app, but not its default look.
- The pointer is drawn by the film, so its places must follow the app's layout by hand.
- Any difference between stand-in and app has to be found and fixed at the swap.
