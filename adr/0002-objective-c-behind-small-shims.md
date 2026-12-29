# 0002: Keep Objective-C behind small shims

- **Status:** Accepted (project default, open to change)
- **Date:** 30 December 2026
- **Decided by:** Project

## Context

Blood 0.0.25 already has much of what a scratchpad needs from macOS: a global shortcut, clipboard text, save and open dialogs, translucent and floating windows, window levels and hiding the Dock icon.

It doesn't cover text recognition, a menu bar item, image drops, Apple events, `bloodnote://` links, clipboard watching or opening at login. [`mac/README.md`](../mac/README.md) lists what Blood has and what it lacks.

## Decision

Use Blood's own packages wherever they do the job. Write Objective-C only where macOS offers no other way, and keep it behind a small shim with a Blood interface:

- **`mac/`**, the package `bloodnote_mac`: one Objective-C file behind a Blood service called `Host`, for the features listed above.
- **`src/native/`**, in the app's pull request [#8](https://github.com/bharathvaj-ganesan/bloodnote/pull/8): a small file for the note's own window, its scrolling, the menu bar's menus and yes-or-no questions. Record 0022 there explains it.

Only what has to talk to macOS is Objective-C. Reading links, building export addresses, escaping and working out positions are plain Blood with tests.

## Options considered

- **One shim for everything:** a single place to look, but the window code belongs with the editor it serves.
- **Leave those features out:** no Objective-C at all, but text from images, the menu bar modes and AutoPaste would go, and the owner asked for Antinote's UX.
- **A helper written in Swift:** nicer APIs, but a second program to sign and talk to.
- **Shell out to system tools:** no native code, but it covers only some of the needs, and passing note text through commands and scripts is risky.
- **Add the features to Blood itself:** the best place for some of them, but we would wait for its releases.

## Consequences

- Tests and headless runs can use the bridge's `Host.Off`, which needs no Mac features.
- The bridge does slow work in the background and reports later, so the app must handle its events.
- The bridge's Objective-C file is about 800 lines. Blood's memory checks cover neither shim, and native code runs with all of the app's rights.
- The bridge works around how `ui` starts an app: it must start before the first window opens, or the link that launched the app is lost. An update of `ui` can break this.
- At every Blood upgrade someone has to check that both shims still work, and whether part of them can go.
- The bridge isn't made for Apple's App Sandbox, which the Mac App Store requires. Selling or giving the app away there would need more work.
