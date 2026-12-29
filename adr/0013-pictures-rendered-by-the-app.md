# 0013: The app renders its own pictures and footage

- **Status:** Accepted (project default, open to change)
- **Date:** 30 December 2026
- **Decided by:** Project

## Context

The README, website and film need pictures of the app. Screen recording needs a macOS permission that isn't available on the Mac that builds Bloodnote. A drawing of the app would be easy to make, but it could show something the app doesn't do.

## Decision

The app gets a mode that draws given notes and steps with its normal drawing code and writes each frame to an image file. Pictures and film footage come from those frames. The notes in them are written for the purpose, never someone's own.

The mode, `--render-demo`, comes with the app in [#8](https://github.com/bharathvaj-ganesan/bloodnote/pull/8) and isn't on `main` yet. Record 0023 there describes how it works. No footage from it is in the film yet.

## Options considered

- **Screen recording on another Mac:** shows exactly what people see, including macOS around the window. It needs somebody with such a Mac each time.
- **Drawings or a web copy of the app:** no work in the app, but they would show our idea of it and not the app itself. The early film cut may use them, and the website's feature cards are such copies and say so.

## Consequences

- The same script should give the same pictures, so they can be made again for each release.
- It needs no permission, and nothing private from a desktop can slip in.
- The frames contain only what the app draws. Translucency, the window's shadow and rounded corners, the menu bar, the Dock and system dialogs come from macOS and will be missing. If the film adds them, it must not suggest something the app can't do.
- A frame made this way doesn't prove that the app works on screen. Real use still has to be tested by hand.
- The mode is extra code to maintain, and it ships in the released app. It must not touch the person's own notes unless they name that folder.
