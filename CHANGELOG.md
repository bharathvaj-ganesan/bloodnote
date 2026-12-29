# Changelog

This file lists what changes in each version of Bloodnote. The version numbers match those on [GitHub Releases](https://github.com/bharathvaj-ganesan/bloodnote/releases).

## 0.1.0 (not released yet)

There is no app to open yet. The parts below are finished, but none of them is connected to a window.

### Look ([#1](https://github.com/bharathvaj-ganesan/bloodnote/pull/1))

- An app icon, a menu bar icon and a wordmark.
- 14 colour themes, seven dark and seven light. You can write your own as a JSON file, and a script checks it for missing colours and poor contrast.

### Working with macOS ([#3](https://github.com/bharathvaj-ganesan/bloodnote/pull/3))

- Reads the text in a picture you drop or copy. Your Mac does the reading, and the picture isn't sent anywhere.
- Collects text as you copy it. It skips what a password manager marks as secret.
- Exports a note as plain text, Markdown or PDF, or sends it to Apple Notes, Obsidian, Bear or another app with its own web-style addresses. Sending to these apps hasn't been tried for real yet.
- Answers `bloodnote://` addresses from other apps, and marks those that would replace a note or share its text, so that the app can ask you first.
- Can sit in the Dock, in the menu bar, in both or in neither, and can open when you log in.

### What a note works out ([#5](https://github.com/bharathvaj-ganesan/bloodnote/pull/5))

- `list`, `math`, `sum`, `avg`, `count` or `code` on the first line changes what the note does. You can choose other words for them.
- Sums inside ordinary sentences, with percentages, variables, units, currencies and cryptocurrencies. Currencies need the day's exchange rates, which nothing downloads yet.
- Checkboxes, bullets and numbered lists, simple Markdown, and short versions of long links.
- Stopwatch, countdown and pomodoro timers.
- Find and replace, and cleaning up text you paste.
