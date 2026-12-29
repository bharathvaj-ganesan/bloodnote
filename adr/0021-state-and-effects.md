# 0021: One state, changed by messages, with outside work queued

- Status: accepted
- Date: 2026-12-30
- Decided by: the app's author

## Context

A note must be saved on every keystroke, and nearly every action also touches the window, the clipboard or the menus. Mixed into the logic, that could only be tested by driving a window.

## Decision

`on(state, message)` in `src/state.blood` changes the whole app and calls nothing outside. What must happen outside goes into `State.fx`. After each turn of the event loop `src/main.blood` carries that out and saves every note whose text changed, before it waits for the next event. Storage is one SQLite file through Blood's own `bsqlite`, in WAL mode.

## Options considered

- **Calling services from the update function.** `ui.app` allows it, but every test would need stand-ins for the window and the database.
- **Saving after a pause in typing.** Fewer writes, but a crash loses the last words.

## Consequences

- Swiping, search, drag to reorder, delete and settings are tested without a window.
- A killed app keeps what was typed up to the last turn of its loop. A power failure can lose the last moments (`synchronous=NORMAL`).
- Scripts and films play the same messages (0023).
