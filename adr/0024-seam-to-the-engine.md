# 0024: One file between the engine and the editor

- Status: accepted
- Date: 2026-12-30
- Decided by: the brief (one module between editor and text logic); the app's author (its shape)

## Context

App and engine were written at the same time. The engine answers in terms of the text; the editor needs to know which bytes are shown where, including inside a shortened link, whose short form is a mix of the note's characters and others.

## Decision

`src/analysis.blood` alone turns the engine's analysis into what layout and view use, and works out which bytes each part of a short link stands for. Settings are the engine's own `Options`. Edits come back as the whole text and selection; the editor finds what changed and keeps one undo step around it.

## Options considered

- **Using the engine's types everywhere.** Less code, but every view would depend on how the engine reports things.
- **Edits as small patches.** Cheaper for long notes, but the engine's edits often touch several lines, such as renumbering.

## Consequences

- An engine change meets the app in one file, and views and layout keep their tests.
- The analysis is copied once more on every keystroke.
- The engine's short links are read back from their text, so a change of that form must be made in both places.
