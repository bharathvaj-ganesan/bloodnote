# 0004: Scope of the first version

- **Status:** Accepted (project default, open to change)
- **Date:** 30 December 2026
- **Decided by:** Project

## Context

Antinote 2.0 does a lot: nine slotted notes, split screen, iCloud sync, extensions and more. Doing all of it would delay a first version. Blood's Mac support also sets a floor: macOS 15 or later on Apple silicon.

## Decision

The first version is for:

- Macs only, with Apple silicon and macOS 15 or later.
- People who download it for free. There are no licence keys and no payments.

It has no iCloud sync. That needs entitlements from a paid Apple developer account, which the project doesn't have.

Slotted notes, split screen and extensions come later.

## Options considered

- **Everything Antinote has:** closest to what the owner asked for, but the first version would come much later.
- **Intel Macs or macOS 14:** Blood doesn't support them.
- **Another way to sync, such as a folder in a cloud drive:** needs no Apple account, but an open database can be damaged by such a service, and edits on two Macs would conflict.

## Consequences

- There is less to build and test before people can try it.
- "Same UX as Antinote" ([0003](0003-antinotes-behaviour-our-own-identity.md)) isn't fully true of the first version. The website and README must say what is missing.
- The app shows its notes on one Mac only. If that Mac is lost and there is no backup, so are they.
- Antinote runs on macOS 14, so some of its users can't switch.
- The way notes are stored should leave room for slotted notes, or adding them means converting everyone's data.
- Being in scope isn't the same as being finished. The app in [#8](https://github.com/bharathvaj-ganesan/bloodnote/pull/8) doesn't use the Mac bridge yet, so text from images, AutoPaste, export, the menu bar item and `bloodnote://` links are missing from it. This record doesn't say whether 0.1.0 waits for them.
