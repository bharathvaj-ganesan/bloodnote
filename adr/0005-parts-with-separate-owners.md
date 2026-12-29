# 0005: Split the repository into parts with one owner each

- **Status:** Accepted. The borders are project defaults, open to change.
- **Date:** 30 December 2026
- **Decided by:** Owner (work in sub-parts); project (the borders)

## Context

The owner asked for the work to be split into sub-parts. Several agents work on them at the same time, each in its own copy. They need borders that keep them out of each other's files.

## Decision

Each part owns its folders, and only that part changes them:

| Part | Folders | Holds |
|---|---|---|
| App | `src/` | Window, editor, storage, settings |
| Engine | `engine/` | What the text means: keywords, sums, conversions, lists |
| Mac bridge | `mac/` | macOS features that Blood lacks |
| Brand | `assets/`, `themes/` | Icon, wordmark, colours |
| Distribution | `tools/`, `.github/`, `README.md`, `CHANGELOG.md` | Build and release |
| Website | `docs/` | The public site and manual |
| Film | `film/` | The launch film |

The app also owns the workspace files in the root. Pictures and the film for the website go in `docs/media/`, put there by the part that makes them. Each part writes its own records in `adr/`.

The engine is pure: its package has no capabilities, so it can't reach files, the network or the clock. The app gives it a note's text and gets back an analysis that says what each piece is and what the results are. The app draws from that. This analysis is the seam between text logic and drawing: the engine knows nothing about pixels, and the app doesn't work out sums. [0030](0030-pure-engine-and-analysis-shape.md) describes its shape.

On this date all the parts are on `main`, and the app uses the engine and the bridge.

## Options considered

- **One package, one line of work:** no borders to agree on, but no work side by side.
- **Split by feature, such as timers or lists:** each feature is complete sooner, but every one of them touches the editor.

## Consequences

- Parts can be written and merged on their own, and the engine can be tested without a window.
- The seam had to be agreed on early. Changing it means changing two parts together.
- Some features cross it. A timer needs a clock and exchange rates need the network, so the app must supply both.
- The whole note is analysed on every key press, so very long notes will feel slower.
- A part can be finished and still not work with the others. The bridge was finished before the app called it, and the two didn't link at first because both had a class of the same name. Someone must test the whole.
