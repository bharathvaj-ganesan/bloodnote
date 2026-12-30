# Architecture decision records

An architecture decision record (ADR) says what was decided for Bloodnote, why, what else was possible and what it costs. Read them before you change something they cover. They describe decisions, not progress: a record can be accepted before the code exists, and says so when that matters.

## Index

| No. | Decision | Status |
|---|---|---|
| [0001](0001-blood-and-its-ui-package.md) | Write the app in Blood, with its `ui` package | Accepted; `ui` and the pinned version are project defaults |
| [0002](0002-objective-c-behind-small-shims.md) | Keep Objective-C behind small shims | Accepted (project default, open to change) |
| [0003](0003-antinotes-behaviour-our-own-identity.md) | Antinote's UI and UX, our own identity | Accepted; the limits are project defaults |
| [0004](0004-scope-of-the-first-version.md) | Scope of the first version | Accepted (project default, open to change) |
| [0005](0005-parts-with-separate-owners.md) | Split the repository into parts with one owner each | Accepted; the borders are project defaults |
| [0006](0006-notes-stay-on-the-mac.md) | Notes stay on the Mac | Accepted (project default, open to change) |
| [0007](0007-links-and-note-text-are-untrusted.md) | Treat links and note text as untrusted | Accepted (project default, open to change) |
| [0008](0008-autopaste-skips-marked-copies.md) | AutoPaste skips copies marked as secret | Accepted (project default, open to change) |
| [0009](0009-themes-as-checked-json.md) | Themes are JSON files with a contrast check | Accepted (project default, open to change) |
| [0010](0010-ad-hoc-signed-github-releases.md) | Release an ad hoc signed zip on GitHub | Accepted; the details are project defaults |
| [0011](0011-static-website-in-docs.md) | A static website in `docs/` | Accepted; the details are project defaults |
| [0012](0012-launch-film-with-hyperframes.md) | Make the launch film with HyperFrames | Accepted; the footage rule is a project default |
| [0013](0013-pictures-rendered-by-the-app.md) | The app renders its own pictures and footage | Accepted (project default, open to change) |
| [0014](0014-one-line-install.md) | Install with one line in Terminal | Accepted; the details are project defaults |
| [0020](0020-own-editor-view.md) | The app draws and edits text itself | Accepted |
| [0021](0021-state-and-effects.md) | One state, changed by messages, with outside work queued | Accepted |
| [0022](0022-panel-window-and-small-shim.md) | A borderless panel, and a small AppKit shim | Accepted |
| [0023](0023-films-drawn-by-the-app.md) | The app draws its own films | Accepted |
| [0024](0024-seam-to-the-engine.md) | One file between the engine and the editor | Accepted |
| [0025](0025-the-bridge-is-state-and-effects.md) | The Mac bridge is one more message and one more effect | Accepted |
| [0026](0026-jetbrains-mono-and-a-choice-of-fonts.md) | JetBrains Mono in notes, and a choice of four fonts | Accepted |
| [0027](0027-pictures-in-notes.md) | A picture is a line that names it, and storage says who may show it | Accepted |
| [0030](0030-pure-engine-and-analysis-shape.md) | A pure engine that analyses the whole note on every change | Accepted |
| [0031](0031-numbers-are-doubles-rounded-when-shown.md) | Numbers are 64-bit floats, rounded only when shown | Accepted |
| [0032](0032-calculations-inside-ordinary-words.md) | Drop the words, but give no answer when what's left is ambiguous | Accepted |
| [0033](0033-exchange-rate-service.md) | Exchange rates from fawazahmed0/exchange-api | Accepted |
| [0034](0034-list-state-lives-in-the-text.md) | Checked items and markers live in the note's text | Accepted |
| [0035](0035-a-tab-marks-a-value-with-text-behind-it.md) | A tab after the `=` marks where a value stands when the line goes on | Accepted |
| [0040](0040-film-story-one-minute-to-midnight.md) | The film tells one party, "One minute to midnight" | Accepted |
| [0041](0041-film-sound-from-cc0-recordings.md) | The film's sound is cut from CC0 recordings | Accepted |
| [0042](0042-app-shots-from-frames-the-app-renders.md) | App shots come from frames the app renders, over drawn stand-ins | Accepted |

| Numbers | For |
|---|---|
| 0001-0019 | The whole project |
| 0020-0029 | The app |
| 0030-0039 | The engine |
| 0040-0049 | The film |

## Who decided

- **Owner:** the repository's owner asked for it.
- **Project:** the coordinating agent, or the author of one part, chose it. Records 0001-0019 mark these "Accepted (project default, open to change)". Records of a single part name its author instead.

If the owner gave no reason, the record says so instead of guessing one.

## Add a record

1. Write one when a choice is hard to undo, affects more than one part, or would puzzle the next person. One decision a file.
2. Take the next free number in the right range and name the file `NNNN-short-title.md`. Numbers are never used twice.
3. Use the headings of the records here: status, date and who decided, then Context, Decision, Options considered and Consequences. Include what gets worse. Keep it to a page.
4. Add it to the index in the same pull request.

Leave out private details and paths on your own computer. This repository is public.

## Replace a record

Fix typos and broken links in place. When a decision changes, write a new record that says "Supersedes NNNN" and why. In the old one, change only the status, to "Superseded by NNNN" with a link, and update the index. The old text stays, so people can see what was believed at the time.
