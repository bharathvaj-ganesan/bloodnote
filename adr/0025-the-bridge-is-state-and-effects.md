# 0025: The Mac bridge is one more message and one more effect

- Status: accepted
- Date: 2026-12-30
- Decided by: the brief (which features, and that links ask first) and the thread that connected the bridge (how)

## Context

`bloodnote_mac` offers the menu bar item, export, text recognition, clipboard watching, `bloodnote://` links and opening at login. The app keeps everything in `State` and does outside work through `Fx` (ADR 0021). Other threads change the same files at the same time.

## Decision

All of it goes through one message, `Msg.Mac`, and one effect, `Fx.Mac`. `src/bridge.blood` holds the state and decides, and is tested without a Mac. `src/bridge_host.blood` calls the bridge and turns its events into messages. The other files hold hooks only.

- **Settings** of the bridge are a row of their own, `mac`, in the settings table. Opening at login isn't stored: macOS knows it, and Settings asks.
- **The app starts in the Dock and the menu bar.** A change needs no restart.
- **A link that `confirm()` names** becomes a native question before anything changes. The question shows the new text, or the name of the app that would get the notes. Only Raycast, Alfred, Shortcuts, Obsidian and Bear may get them; a list of refused schemes would always miss some that leave the Mac.
- **Links are limited**, because any web page can open them: 100,000 bytes of text each, and ten a minute that add text or ask something. The rest are ignored.
- **The first line of a note becomes its title** in Apple Notes, Bear and PDF, and leaves the body, unless it is a list item or over 100 bytes: then it stays in both. Obsidian gets the whole text, because its titles are file names, which lose characters.
- **AutoPaste stays with the note it began in**, also while another one is shown, and ends when that note goes.

## Options considered

- **Calls to the bridge from `State` itself.** Shorter, but then no test runs without a Mac.
- **Keeping the settings in `Prefs`.** They would mix with how notes look and read, in a file that others were changing.

## Consequences

- A script can export with `export txt|md|pdf PATH`, without the save dialog. `--clipboard NAME` keeps tests away from the person's clipboard.
- Text wins over a picture when the clipboard holds both. A copied image file is read, not named.
