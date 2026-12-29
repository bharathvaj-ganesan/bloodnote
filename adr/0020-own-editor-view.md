# 0020: The app draws and edits text itself

- Status: accepted
- Date: 2026-12-30
- Decided by: the app's author, after reading `ui` 0.0.25

## Context

A note needs coloured words, answers that aren't in its text, links drawn short, checkboxes in the gutter and struck-out lines. `ui`'s multi-line editor (`View.editor`, `pkg/ui/editor.blood`) takes one style for its whole text, and nothing can be added to a line that isn't in the text.

## Decision

`src/layout.blood` turns a note and its analysis into rows of characters with places. `src/editor.blood` moves the caret, selects, edits and undoes on those rows. `src/view.blood` paints them with `View.paint_text` and `View.paint_rect` in one group whose `on_input` gets keys, text, input methods and the pointer. Word and character boundaries come from `ui.edit_step` and `ui.edit_run`.

## Options considered

- **`ui`'s editor with a layer painted over it.** Its caret and line breaks would not know about answers and short links.
- **An `NSTextView` in the window.** It does most of this, but the editor would then be Objective-C, not Blood.

## Consequences

- Layout and editing are plain functions with tests that need no window or font.
- What AppKit text views do for free is missing until built: spell checking, Look Up, dragging selected text, right-to-left paragraphs. VoiceOver reads the note as one text and can't move through it.
- Each keystroke analyses and lays out the whole note: about 1.4 ms for a 100 kB note with 1,200 links on an Apple Silicon Mac. Time grows with the note's length.
- What isn't shown, such as a checked item's ` /x`, has no place in the rows, so caret and clicks can't land in it. Deleting needed rules of its own.
