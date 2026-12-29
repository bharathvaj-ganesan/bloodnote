# 0003: Antinote's UI and UX, our own identity

- **Status:** Accepted. The limits are project defaults, open to change.
- **Date:** 30 December 2026
- **Decided by:** Owner (same UI and UX, blood theme); project (the limits)

## Context

The owner asked for an app with the same UI and UX as [Antinote](https://antinote.io/), in a blood theme. Antinote is a paid Mac app by another developer. Bloodnote's repository is public, so anything in it is published.

## Decision

Follow Antinote in how the app is laid out and how it behaves: gestures, keywords, shortcuts and window modes.

Make everything else ourselves: the name, icon, themes, words and code. No file from Antinote goes into the repository: no images, sounds, fonts, theme files, manual text or parts of its app. Its public site and manual are for reading.

Say on the website and in the README that Bloodnote is independent and not affiliated with Antinote, and link to the original.

## Options considered

- **Copy the look and the assets too:** closest to the original, but we have no right to publish them.
- **Take only the idea and design a new interface:** the least dependent on Antinote, but not what the owner asked for.

## Consequences

- Antinote settles most questions about behaviour, so there is less to design.
- Where its manual is silent, we decide for ourselves. Those choices belong in the documentation, as in [`mac/README.md`](../mac/README.md).
- Our own files and a notice of independence don't settle every question. A free app that looks and works like a paid one may still draw a complaint from its maker or its users. No legal review is on record.
- Antinote keeps changing. "The same" has no fixed version yet, so parts can drift towards different ones. Our reading of its manual was of the pages for version 2.0.
- Integrations written for `antinote://` don't work with `bloodnote://`.
- Every contributor has to keep to the rule about files. Nothing checks it automatically.
