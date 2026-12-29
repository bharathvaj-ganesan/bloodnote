# Bloodnote

A scratchpad for your Mac. Press Option-A, type, and press it again to go back to what you were doing. Notes can do sums, convert units and currencies, keep checklists and run timers. Written in [Blood](https://blood-lang.org).

[![Watch the film](docs/media/film.jpg)](docs/media/film.mp4)

[Watch the film](docs/media/film.mp4) or visit [the website](https://bharathvaj-ganesan.github.io/bloodnote/).

## Download

Get `bloodnote-mac-arm64.zip` from [Releases](https://github.com/bharathvaj-ganesan/bloodnote/releases). You need a Mac with Apple silicon and macOS 15 or later.

Apple hasn't checked this app, so your Mac blocks it the first time:

1. Unpack the zip and move Bloodnote to Applications.
2. Open it. Your Mac says it can't verify the app. Close that message without moving the app to the Trash.
3. Open System Settings, then Privacy & Security, and scroll down to the message about Bloodnote.
4. Choose Open Anyway, and enter your login password when your Mac asks. The button goes away about an hour after step 2. If it's gone, open the app again.

These are [Apple's own steps](https://support.apple.com/guide/mac-help/open-an-app-by-overriding-security-settings-mh40617/mac). If your work or school manages your Mac, it may not let you do this.

You do this once for each version you download. If you'd rather not, you can [build it yourself](#build-it-yourself).

To check a download, put the `.sha256` file from the same release beside it and run `shasum -a 256 -c bloodnote-mac-arm64.zip.sha256`.

To update, replace the app. Your notes stay where they are.

![The Bloodnote window with a note in it](docs/media/app.png)

## What it does

You swipe through a stack of notes with two fingers. Swiping past the newest one starts a new note, and an empty note disappears when you leave it. Nine more notes have fixed places, for what you always come back to.

The first word of a note can turn it into something else:

| First line | What the note does |
|---|---|
| `list` | Makes every line an item to check off |
| `math` | Works out lines that end in `=`, with variables, units and currencies |
| `sum` | Adds up the numbers |
| `avg` | Averages the numbers |
| `count` | Counts items, lines, words and characters |
| `code` | Leaves the text alone, for code |
| `paste` | Adds whatever you copy next, until you press Escape |
| `timer 5` | Counts down five minutes. `timer` alone is a stopwatch, and `timer pomo` is a pomodoro. |

A title can follow a colon, as in `list: Groceries`. Type `/` at the start of a line to see the words.

It also does this:

- Pasted text loses its formatting. Long links are shown short, but stay whole when you copy them.
- An image dropped on a note becomes text. Your Mac reads it, and the image isn't sent anywhere.
- Headings, bold, italic, underline and strikethrough use simple Markdown marks.
- Notes can go to plain text, Markdown, PDF, Apple Notes, Obsidian or Bear.
- Deleted notes can be brought back until the trash is emptied.
- Other apps and scripts can use `bloodnote://` addresses. This makes a note:

  ```sh
  open "bloodnote://x-callback-url/createNote?content=Buy%20milk"
  ```

## Shortcuts

| Keys | Does |
|---|---|
| Option-A | Shows or hides Bloodnote from any app |
| Command-[ and Command-] | Goes to the previous or next note |
| Command-1 | Goes to the newest note |
| Command-Shift-1 | Moves this note to the front |
| Command-D | Deletes this note |
| Command-T | Switches between the stack and the nine fixed notes |
| Command-Shift-T | Shows one of each side by side |
| Command-F | Searches all notes |
| Command-Shift-F | Finds and replaces in this note |
| Command-Shift-K | Checks off a line |
| Command-Shift-M | Changes a line between checkbox, bullet and number |
| Command-B, Command-I, Command-U | Bold, italic, underline |
| Command-Shift-X | Strikethrough |
| Command-Shift-H | Changes the heading level |
| Command-/ | Comments a line out |
| Option-Up and Option-Down | Moves a line |
| Command-Shift-V | Pastes without changing the text |
| Command-click | Opens a link |
| Command-S | Exports to the place you chose in Settings |
| Command-P | Keeps the window above others |
| Command-W | Closes the window |

You can change Option-A in Settings.

## Your notes and the network

Your notes are on your Mac, in `~/Library/Application Support/Bloodnote`. Copy that folder to back them up. They aren't encrypted by Bloodnote.

The only thing Bloodnote asks the network for is exchange rates, for currencies in `math` notes. They come from the free [exchange-api](https://github.com/fawazahmed0/exchange-api). The request doesn't contain anything from your notes, and you can turn it off in Settings. There is no account, no sync, no tracking and no update check. When you open a link or send a note to another app, that app does what it always does.

To remove everything, delete the app and that folder.

## Size and memory

**TODO: not measured yet.** Measure the released 0.1.0 zip and app, and say on which Mac and macOS version.

| | Bloodnote 0.1.0 |
|---|---|
| Download | TODO |
| Installed | TODO |
| Memory when idle, the "Footprint" | TODO |

## Themes

![All 14 themes side by side](assets/themes.png)

Bloodnote comes with 14 themes, seven dark and seven light. Bloodnote Dark and Bloodnote Light are the defaults. A theme is a JSON file with a name and colours, and [`themes/README.md`](themes/README.md) explains each field. To make your own:

1. Copy the file in [`themes/`](themes) that is closest to what you want, and change its name and colours. `python3 assets/check_themes.py my-theme.json` tells you if a field is missing or a colour is hard to read.
2. In Settings, Appearance, open your theme folder and put the file there.
3. Reload the themes in the same place, then choose yours.

## Known limits

- It runs only on Macs with Apple silicon.
- Notes don't sync between Macs, and there is no iPhone or iPad app.
- There are no extensions.
- Apple hasn't checked the app. After an update, your Mac may ask again for permissions you already gave.
- Blood itself is at an early stage and still changing.

## Build it yourself

You need a Mac with Apple silicon, macOS 15 or later, Xcode 16.3 or later, and [Blood 0.0.25](https://github.com/anomalyco/blood/releases/tag/v0.0.25). Older versions of Xcode have a compiler that [Blood can't link with](https://github.com/anomalyco/blood/issues/1926).

```sh
git clone https://github.com/bharathvaj-ganesan/bloodnote
cd bloodnote
blood pkg fetch    # once, for Blood's own packages
blood test
tools/bundle.sh    # makes build/Bloodnote.app
```

An app you build yourself opens without the steps above.

`tools/release.sh` makes the zip, its checksum and the release notes, and shows what it would publish. The version is in `tools/VERSION`. If you have an Apple Developer ID, the top of `tools/bundle.sh` says how to sign with it.

## License

[MIT](LICENSE). The app also contains other people's work, listed in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

Bloodnote is independent. It is not affiliated with Antinote, or with the makers of Blood.

## Thanks

To [Antinote](https://antinote.io) for the idea and for the design that Bloodnote follows. And to Anomaly for Blood and its window toolkit.
