# 0010: Release an ad hoc signed zip on GitHub

- **Status:** Accepted. The details are project defaults, open to change.
- **Date:** 30 December 2026
- **Decided by:** Owner (releases modelled on transfuse); project (the details)

## Context

The owner asked for distribution like [transfuse](https://github.com/s-kris/transfuse): a zip on GitHub Releases, and a README with a film and clear first steps.

macOS blocks a downloaded app unless Apple has notarised it, which takes a Developer ID certificate from a paid account. The project has none.

## Decision

Publish `bloodnote-mac-arm64.zip` on GitHub Releases with its SHA-256 checksum. The app is signed ad hoc, which lets it run but doesn't say who made it. The README and website explain how to allow it: try to open it once, then choose Open Anyway in System Settings, Privacy & Security.

The scripts can also sign with a Developer ID and have Apple notarise the app once somebody has a certificate. A Homebrew tap may follow; a template for it is ready.

All of this is in pull request [#2](https://github.com/bharathvaj-ganesan/bloodnote/pull/2). Nothing has been released.

## Options considered

- **Pay for a Developer ID now:** the app would open without the detour. This is the best upgrade and needs only the owner's decision.
- **The Mac App Store:** easy to install, but it needs a paid account and the App Sandbox, which the bridge isn't made for ([0002](0002-objective-c-behind-small-shims.md)).
- **Source only:** no warning to get past, but few people would build it.

## Consequences

- Releases cost nothing.
- Some people will give up at the warning, and some Macs are set up so that Open Anyway isn't allowed. Those people can only build the app themselves or wait for a notarised one.
- We are asking people to override a protection. The checksum shows that a download arrived whole, but it sits beside the zip. Someone who can replace one can replace both.
- People repeat the steps for every version. macOS may also ask again for permissions they already gave, such as the one for Apple Notes.
- The app doesn't look for updates ([0006](0006-notes-stay-on-the-mac.md)), so people have to check the releases page themselves.
- Nobody has clicked through Open Anyway with Bloodnote yet, and notarising has been tried only with stand-ins for Apple's tools. The first real attempts may find problems.
- The GitHub workflows that build changes and draft releases aren't in the pull request yet. Until they are, a release depends on somebody's own Mac.
