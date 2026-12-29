# 0030: A pure engine that analyses the whole note on every change

- Status: accepted
- Date: 2026-12-30
- Decided by: the project's brief (a pure package, the parts of the result); the engine's author (whole-note analysis, one line record for each line, nested spans)

## Context

The app shows colours, answers, list markers and links that depend on a note's text, and must redraw them at every keystroke. App and engine were written at the same time by different authors, so the interface had to be small and settled early. The text is the person's; anything computed must not end up in it by accident.

## Decision

`bloodnote_engine` has `caps: []` and no FFI. Time, rates and settings are arguments. One call, `analyze(text, caret, options)`, reads the whole note afresh and returns plain data: spans, virtual text, one record for each line, links, variables and a hint. Offsets are UTF-8 byte offsets on character boundaries.

Spans may nest, sorted by start with the longer first; `runs` flattens them. Answers are virtual text, never part of the note. Edits are functions from text and selection to text and selection.

## Options considered

- **Update only what changed.** Faster for huge notes, but a variable, an `ans` or a fence can change every line below it, and stale state is a kind of bug the whole-note call can't have.
- **Flat runs only.** Easier to draw, but "bold inside a heading inside a checked item" has to be flattened by everyone who wants the structure.
- **Write answers into the note.** Simple to copy and export, but they would go stale and get in the way of editing.

## Consequences

- The engine is tested without a window, clock or network, with random text.
- 2,000 lines take about 0.7 ms on an Apple M4 Pro; time grows with length, so 20,000 lines of math take about 7 ms on every keystroke.
- Every call allocates the whole result again.
- The app must map byte offsets to its own text positions, and must hide the marker and trigger ranges itself.
- Exports that should show answers need a separate call, `text_with_results`.
