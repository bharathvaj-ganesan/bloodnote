# 0027: A picture is a line that names it, and storage says who may show it

- Status: accepted
- Date: 2026-12-30
- Decided by: the owner (pictures in notes, pasted from the clipboard); the author of this change (how)

## Context

Until now a pasted picture was read for its text and thrown away. A note is one plain text (record 0034), and undo, copy, search and storage rely on that. Links from web pages and pasted text can put any words into a note (record 0007), so the text must not be able to show a picture that isn't the note's. Version 0.1.0 may still open the same notes file.

## Decision

- **In the text** a picture is a line of its own, `[picture:` and 32 letters from a to p and `]`. The letters come from the SHA-256 of the stored file. There are no digits in it, so 0.1.0 finds nothing to calculate with and shows it as a line of text.
- **In storage** `pictures` holds each file once, as a blob in the notes' own SQLite file. `note_pictures` says which note may show which picture. Only an import, or a paste of what Bloodnote itself has just copied, adds a row, and such a paste only for pictures that the first note could show. A name that arrives any other way stays text.
- **On the way in** every picture is decoded, turned upright, brought to sRGB, scaled down to 4096 pixels a side and written afresh, photographs as JPEG and the rest as PNG. Nothing of the original's metadata is left. Files over 100 MB or 100 megapixels are refused.
- **The bytes are stored first**, then the right to show them, then the note's text. A crash in between leaves at most a picture that nobody names.
- **Clean-up** runs at the start, when there is nothing to undo or paste yet: rights whose note no longer names the picture go, then pictures without any right. Destroying a note takes its pictures at once, but for those just copied and those just coming in. Notes in The Void keep theirs.
- **The editor** treats the line as one character. `Doc.replace` puts a line break wherever an edit would join a picture with text, so no edit needs a rule of its own.
- **Drawing:** the bridge decodes for the size on screen, beside the event loop. The window keeps what is on screen or half a screen away, and up to 8 MB of what was.

## Options considered

- **Files in a folder, with their paths in the text.** Easy to look at in Finder, but a path in the text is what a link could forge, a note and its pictures could part, and saving would no longer be one step.
- **The picture itself in the text,** as base64. Every keystroke analyses, lays out and saves the whole text.
- **An object character** with the pictures beside the text, by their order. Short, but every edit, undo and paste would have to keep the two in step, and 0.1.0 could break that without a sign.
- **A name nobody can guess instead of `note_pictures`.** Names travel: they were on the clipboard, or are in an old export.
- **Keeping the original file.** No loss, but private facts hide in many places of many formats, and a HEIC opens in few browsers after an export.

## Consequences

- Undo, storage, The Void and moving lines needed nothing new. Search, copy, export and links to other apps had to learn to leave the name out.
- A photograph is compressed a second time, wide-gamut colours are cut to sRGB, and an animation isn't taken at all.
- The notes file grows by the size of the pictures. Space that is freed is used again, but the file doesn't shrink.
- 0.1.0 shows the line as text. Who changes it there loses the picture at the next start of a newer version.
- Another app gets a single picture as an image; from a selection with text it gets `[Picture]`, and so do Apple Notes, Obsidian and Bear. Copied pictures are forgotten as Bloodnote's own when it quits.
