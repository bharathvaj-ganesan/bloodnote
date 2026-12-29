# 0008: AutoPaste skips copies marked as secret

- **Status:** Accepted (project default, open to change)
- **Date:** 30 December 2026
- **Decided by:** Project, in the Mac bridge

## Context

With AutoPaste on, everything the person copies in any app lands in the open note. That can include a password from a password manager, which would then sit in a file that isn't encrypted ([0006](0006-notes-stay-on-the-mac.md)).

Many such apps mark what they copy. [nspasteboard.org](https://nspasteboard.org) describes the markers "concealed", "transient" and "generated".

## Decision

While AutoPaste is on, the bridge looks at the markers before it reads the text. If a copy has one of those three, or an older marker used by 1Password, KeeWeb or some text expanders, the text isn't read. The app is told only that something was skipped.

Files, images and text over 1 MB are skipped too. The bridge watches only while the app asks it to, which must be only while AutoPaste is on, and starts with the next copy, not with what is already on the clipboard.

## Options considered

- **Take everything:** simple, but passwords would end up in notes.
- **Guess what looks like a password:** would catch some copies without a marker, but would also drop codes and numbers people meant to keep.
- **Leave out certain apps by name:** clear, but the list would never be complete.

## Consequences

- Passwords from apps that use the markers stay out of notes.
- An app that sets no marker isn't recognised, so a password copied from a web page or a text file still lands in the note. The manual should say so.
- Someone who copies a marked item on purpose may wonder why it is missing. The app shows that it skipped something.
- macOS doesn't announce copies, so the bridge looks five times a second. Two copies within a fifth of a second count as one, and it uses a little power while it is on.
- It was tried in the app with a clipboard of its own: a marked copy was skipped and said so. No real password manager was tried.
- This covers only AutoPaste. Pasting a password by hand still works.
