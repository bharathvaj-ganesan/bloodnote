# 0022: A borderless panel, and a small AppKit shim

- Status: accepted
- Date: 2026-12-30
- Decided by: the brief (a rounded card without a title bar; Objective-C only where macOS offers no other way) and the app's author (how)

## Context

`ui`'s standard window has a title bar. Its floating panel is a borderless card, but floats above everything on every Space, can't be resized, and drops the phase of trackpad events, so a page can't know when the fingers lift.

## Decision

The note is `ui.app`'s floating panel. `src/native/shell.m` gives it an ordinary level, moves it to the Space in front, rounds it, and lays a view over it that takes only scroll events, with their phases. The app moves and resizes the window itself from pointer events. The shim also fills the menu bar from a table in `src/command.blood`, and asks yes or no with `NSAlert`. It also downloads the exchange rates of 0033 with `NSURLSession`, because Blood calls its own TLS unaudited and not for production.

## Options considered

- **A standard window with its title bar hidden.** Native resizing blocks the event loop, and `ui` can't lay out text anew meanwhile.
- **A changed copy of `ui`.** It would have to follow every Blood release.

## Consequences

- Text wraps while the window is being resized.
- Dragging the note to a screen edge doesn't tile it, and there is no native full screen.
- The shim relies on two C functions of `ui` (`blood_mac_nswindow`, `blood_ui_post_event`) and on it sending scroll events to a view above its own. Check these when changing Blood's version.
