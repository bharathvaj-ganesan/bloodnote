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

On this date `main` holds the brand, the bridge and the engine. The others are in pull requests: the app in [#8](https://github.com/bharathvaj-ganesan/bloodnote/pull/8), distribution in [#2](https://github.com/bharathvaj-ganesan/bloodnote/pull/2), the website in [#4](https://github.com/bharathvaj-ganesan/bloodnote/pull/4) and the film in [#7](https://github.com/bharathvaj-ganesan/bloodnote/pull/7).

## Options considered

- **One package, one line of work:** no borders to agree on, but no work side by side.
- **Split by feature, such as timers or lists:** each feature is complete sooner, but every one of them touches the editor.

## Consequences

- Parts can be written and merged on their own, and the engine can be tested without a window.
- The seam had to be agreed on early. Changing it means changing two parts together.
- Some features cross it. A timer needs a clock and exchange rates need the network, so the app must supply both.
- The whole note is analysed on every key press, so very long notes will feel slower.
- A part can be finished and still not work with the others. The bridge is on `main`, for example, but the app doesn't call it yet. Someone must test the whole.
