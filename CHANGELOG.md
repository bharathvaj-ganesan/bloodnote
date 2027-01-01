# Changelog

This file lists what changes in each version of Bloodnote. The version numbers match those on [GitHub Releases](https://github.com/bharathvaj-ganesan/bloodnote/releases).

## 0.1.2 (not released yet)

- You can install and update Bloodnote with one line in Terminal: `curl -fsSL https://bharathvaj-ganesan.github.io/bloodnote/install.sh | sh`. The [script](https://github.com/bharathvaj-ganesan/bloodnote/blob/main/docs/install.sh) is short, so read it first.
- Bloodnote is built with Blood 0.0.30. The app is 0.8 MB smaller and takes less memory while it starts, and letters keep more even distances.

## 0.1.1 (2026-12-30)

Notes can hold pictures now, and they are easier to read.

- Paste or drop a picture and it stays in the note. Click it to select it, press Space to open it large, right-click it for more. PNG, JPEG, HEIC, TIFF, WebP and still GIF work.
- The text in a picture is one command away: "Get Text from Picture". If you would rather have the text at once, as in 0.1.0, choose that in Settings, Editor. Command-Shift-V does the other one of the two.
- Bloodnote removes the place, the camera and other private facts from pictures, and keeps the pictures in your notes file on your Mac. Markdown and PDF exports include them. Plain text, Apple Notes, Obsidian and Bear get the word `[Picture]` instead.
- Notes are easier to read: the text is larger and set in JetBrains Mono with quieter checkboxes, and Settings has a choice of four fonts.
- Tab, the arrow keys and a click take the caret past a calculated value, and you can write on behind it without changing the calculation.
- The pointer is a hand over everything you can click, in Settings and on the note.
- The app carries the full license texts of the work it contains, and the repository has them all in `licenses/`.

## 0.1.0 (2026-12-30)

The first version. Bloodnote is a scratchpad for Macs with Apple silicon and macOS 15 or later.

### Notes and the window

- Option-A shows and hides Bloodnote from any app. You can choose other keys.
- Swipe between notes with two fingers. Swiping past the newest one starts a new note, and an empty note disappears when you leave it.
- Checkboxes, bullets, numbered lists and simple Markdown work in any note. Long links are shown short.
- Pasted text loses its fonts, bullets, numbers and indents. Command-Shift-V pastes it unchanged.
- Search all notes, or find and replace in one.
- Deleted notes wait in The Void, where you can bring them back until it is emptied.
- 14 themes, seven dark and seven light, and five papers. You can write your own theme as a JSON file.

### Keywords, sums and timers

- `list`, `math`, `sum`, `avg`, `count` or `code` on the first line changes what a note does. You can choose other words for them.
- Sums inside ordinary sentences, with variables, percentages and units.
- Currencies and cryptocurrencies, with exchange rates downloaded at most once a day and only when a note needs them. You can switch that off.
- `timer` starts a stopwatch, a countdown or a pomodoro.

### With the rest of your Mac

- Bloodnote sits in the Dock, the menu bar, both or neither, or drops down from its menu bar icon. It can open at login.
- Export a note as plain text, Markdown or PDF, or send it to Apple Notes, Obsidian or Bear.
- Drop or paste a picture to get the text in it. Your Mac does the reading.
- Type `paste` and Return to collect what you copy. Copies marked as secret are skipped.
- Other apps can make, add to, find and open notes with `bloodnote://` links. Bloodnote asks before a link replaces a note or hands notes to another app. Only Raycast, Alfred, Shortcuts, Obsidian and Bear can get them.

### Known gaps

- Sending to Apple Notes, Obsidian and Bear hasn't been tried with the real apps.
- There are no slotted notes, split screen, automatic backups, extensions or sync.
- The notes file isn't encrypted. For a backup, copy `~/Library/Application Support/Bloodnote`.

### First open

Apple hasn't checked this app, so your Mac blocks it the first time.

1. Unpack the zip and move Bloodnote to Applications.
2. Open it, and close the message without moving the app to the Trash.
3. Go to System Settings, Privacy & Security, and choose Open Anyway.

A Mac managed by your work or school may not allow this.
