# 0035: A tab after the `=` marks where a value stands when the line goes on

- Status: accepted
- Date: 2026-12-30
- Decided by: the owner (text may follow a shown value, and the value stays right); the author of this change (the tab)

## Context

Answers are virtual text (record 0030) and used to stand only at the end of a line. The owner wants to put the caret behind an answer and write on: `a + b = 61.00 for two`. The text alone must say where the answer stands, because everything about a note lives in its text (record 0034). But `5 + 3 = 8`, typed out, already means something: what follows the last sign counts, and it is part of the sum in `sum` notes.

## Decision

A tab after the `=`, or after the spaces behind it, marks the answer's place: `a + b =\t for two`. Only what stands before the tab is worked out, and the answer is drawn in place of the tab. The rest of the line is text, whatever it says. If there is no calculation before the tab, it is an ordinary tab and the line reads as it always did.

The app writes the tab only when something is typed, pasted or joined behind an answer, and takes it out again when nothing is left there. Moving the caret behind an answer changes no text. At the end of a line both sides of the answer are the same byte, so the editor keeps one bit, `Doc.past`, for the side.

## Options considered

- **Everything after the first `=` is text.** No mark needed, but it changes what existing notes say: `x: 5 + 3 = 8`, and sums with typed answers.
- **Guess from the text behind the sign**, words or a number. `= 61.00 for 2 people` would change the calculation as it is typed.
- **An invisible or rare character.** It can't meet an existing note, but it travels unseen into other apps, and a version that doesn't know it draws a hole and shows no answer even at the end of a line.
- **Keep the place beside the text.** Every edit, undo and paste would have to keep the two in step.

## Consequences

- Copy, paste, undo, search and storage need nothing special. Copied text holds the tab, not the answer, as before.
- Version 0.1.0 opens such notes and shows the text with a gap, without the answer. With nothing behind the tab it shows the answer too.
- Notes from 0.1.0 in which Tab was pressed after `=`, and text typed behind it, now show the answer that had vanished.
- A pasted table row such as `5 + 3 =⇥8` now shows its answer and keeps the 8 as text; in a `sum` note the 8 no longer counts, the answer does.
