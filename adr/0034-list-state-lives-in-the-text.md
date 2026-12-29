# 0034: Checked items and markers live in the note's text

- Status: accepted
- Date: 2026-12-30
- Decided by: the engine's author

## Context

An item can be checked by a click, a shortcut, or by typing `/x` at its end, after which the trigger disappears. Notes are plain text and should survive export, search and other editors. The state has to be kept somewhere.

## Decision

The text is the only place. In a note with the list keyword a checked item ends in ` /x`; elsewhere it starts with `[x] ` or `- [x] `. Numbers are plain digits in the text, renumbered by edits, and nested labels such as `b.` and `iv.` are only drawn. The analysis reports the ranges to hide.

An odd number of triggers means checked, so typing it again unchecks. Copying a list note gives Markdown boxes (`- [x] `) instead of the trigger.

## Options considered

- **Store the state beside the text**, by line. The text stays clean, but every edit, undo and paste from outside must keep the two in step.
- **Use `[x] ` in list notes as well.** One way for both, but the marker isn't what the person typed, and list notes ignore inline markers in the reference.

## Consequences

- Undo, storage and search need nothing special, and the engine keeps no state between calls.
- The app has to hide text and keep the caret out of it, which is the fiddliest part of the editor.
- Changing the check trigger in the settings unchecks the items checked with the old one and shows it.
- An item that really ends in ` /x` can't be written. The engine only spares triggers that end a path or an address.
- Unchecking writes the usual form, so `[ ] a` and `- [] a` may come back as `[] a` and `- [ ] a`.
