# 0001: Write the app in Blood, with its `ui` package

- **Status:** Accepted. The choice of `ui` and the pinned version are project defaults, open to change.
- **Date:** 30 December 2026
- **Decided by:** Owner (Blood); project (`ui`, version)

## Context

Bloodnote is a small native Mac app. The owner asked for it to be written in [Blood](https://github.com/anomalyco/blood), Anomaly's programming language. No reason was recorded.

Blood calls itself early pre-alpha and promises no backward compatibility before 1.0. It comes with `ui`, a package that draws native windows on the GPU.

## Decision

Write the app in Blood and draw its window with `ui`. Pin the toolchain to Blood 0.0.25. That version was already on the Mac that builds Bloodnote, and [transfuse](https://github.com/s-kris/transfuse), the model for our releases ([0010](0010-ad-hoc-signed-github-releases.md)), uses it.

Moving to another version is a change of its own, with the tests run again.

## Options considered

- **A Swift front end over Blood code:** gives Apple's own text editing and controls, but adds a second language and a border through the middle of the app.
- **A web view:** makes text layout easy, but most of the front end would be HTML and JavaScript instead of Blood.
- **Following the newest Blood:** gets fixes sooner, but any release may break the build.

## Consequences

- Most of the app is in one language, and its logic can be tested without a window.
- `ui` doesn't have everything macOS offers. The gaps need Objective-C ([0002](0002-objective-c-behind-small-shims.md)).
- Mac text fields bring spell checking, input methods and full VoiceOver support. Here the app has to build its own editor and those with it. Record 0020, in the app's pull request [#8](https://github.com/bharathvaj-ganesan/bloodnote/pull/8), lists what is missing.
- Each Blood upgrade may mean rewriting code. Version 0.0.26 is already out.
- Blood's [security policy](https://github.com/anomalyco/blood/blob/v0.0.25/.github/SECURITY.md) gives fixes only to the latest release and `dev`. A pinned 0.0.25 gets none, and it isn't settled who watches for them.
- The same policy says that the ownership checker still accepts some unsafe programs, and that Blood's TLS is unaudited. The app shouldn't rely on that TLS without a decision of its own.
- Few people know Blood, so fewer can contribute.
- The pin isn't on `main` yet. It arrives with the root workspace file in [#8](https://github.com/bharathvaj-ganesan/bloodnote/pull/8), and the build scripts in [#2](https://github.com/bharathvaj-ganesan/bloodnote/pull/2) check it as well.

## Later

- **1 January 2027:** the pin moved from 0.0.25 to 0.0.30. The owner asked for the newest version. Little had to change: `ui.app.Size` is `ui.Size` now, and `bsqlite` has to be allowed random numbers, which Bloodnote doesn't use. `tools/toolchain.sh` asks for the pinned version by name and downloads it when it isn't installed, because a newer Blood no longer follows an older pin in `workspace.blood` on its own. A next move has to change `workspace.blood`, `package.lock`, `tools/toolchain.sh`, the GitHub workflow with its checksum, and the three Blood files in `licenses/`.
