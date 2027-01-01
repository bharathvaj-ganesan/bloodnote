# Bloodnote

A scratchpad for your Mac. Press Option-A, type, and press it again to go back to what you were doing. Notes can do sums, convert units and currencies, keep checklists and pictures, and run timers. Written in [Blood](https://blood-lang.org).

```sh
curl -fsSL https://bharathvaj-ganesan.github.io/bloodnote/install.sh | sh
```

<p align="center">
  Paste it into your terminal. Free and open source, for Macs with Apple silicon.
</p>

[![Watch the film](docs/media/film.jpg)](docs/media/film.mp4)

[Watch the film](docs/media/film.mp4) or visit [the website](https://bharathvaj-ganesan.github.io/bloodnote/).

## Download

You need a Mac with Apple silicon and macOS 15 or later. Bloodnote isn't signed with an Apple developer certificate, and Apple hasn't checked it. If your work or school manages your Mac, its rules come first, so ask there before you install it.

### With one line in Terminal

The line at the top downloads the latest release from GitHub and puts Bloodnote into Applications, or into the Applications folder in your home folder if you can't write to the first. It needs no password and changes no settings. [Read the script](docs/install.sh) before you run it, as you should with any script from the internet.

An app that arrives this way isn't marked as downloaded from the internet, so macOS doesn't ask you before it opens the first time. The script compares the download with the checksum published in the same release. That catches a damaged download. It wouldn't catch a release that someone changed after breaking into the GitHub account.

- **Update:** run the same line again. If Bloodnote is open, quit it and open it again afterwards.
- **Get a certain version:** put it at the end, as in `| sh -s 0.1.1`.
- **Use another folder:** put it before `sh`, as in `| BLOODNOTE_FOLDER="$HOME/Tools" sh`. With `BLOODNOTE_OPEN=0` there, the app doesn't open at the end.
- **Remove:** delete the app. Your notes stay in `~/Library/Application Support/Bloodnote` until you delete that folder too.

### With the zip

Get `bloodnote-mac-arm64.zip` from [Releases](https://github.com/bharathvaj-ganesan/bloodnote/releases). Your Mac blocks the app the first time:

1. Unpack the zip and move Bloodnote to Applications.
2. Open it. Your Mac says it can't verify the app. Close that message without moving the app to the Trash.
3. Open System Settings, then Privacy & Security, and scroll down to the message about Bloodnote.
4. Choose Open Anyway, and enter your login password when your Mac asks. The button goes away about an hour after step 2. If it's gone, open the app again.

These are [Apple's own steps](https://support.apple.com/guide/mac-help/open-an-app-by-overriding-security-settings-mh40617/mac). If your work or school manages your Mac, it may not let you do this.

You do this once for each version you download. If you'd rather not, you can [build it yourself](#build-it-yourself).

To check a download, put the `.sha256` file from the same release beside it and run `shasum -a 256 -c bloodnote-mac-arm64.zip.sha256`.

To update this way, replace the app. Your notes stay where they are.

![A math note in Bloodnote, drawn by the app itself](docs/media/app.png)

## What it does

You swipe through a stack of notes with two fingers. Swiping past the newest one starts a new note, and an empty note disappears when you leave it.

The first word of a note can turn it into something else:

| First line | What the note does |
|---|---|
| `list` | Makes every line an item to check off |
| `math` | Works out lines that end in `=`, with variables, percentages, units and currencies |
| `sum` | Adds up the numbers |
| `avg` | Averages the numbers |
| `count` | Counts items, lines, words and characters |
| `code` | Leaves the text alone and colours it as code |

A title can follow a colon, as in `list: Groceries`. Type `/` at the start of a line to see the words, and choose others in Settings.

Type `timer 5` and Return for a countdown of five minutes. `timer` alone is a stopwatch, and `timer pomo` is a pomodoro.

You can write on behind an answer. Tab, the arrow keys or a click take the caret past it, and what you type there doesn't change the calculation. Clicking the answer itself copies it.

It also does this:

- Lines that start with `[]`, `-` or `1.` become checkboxes, bullets and numbered items in any note.
- Pasted text loses its list marks. Long links are shown short, but stay whole when you copy them.
- Headings, bold, italic, underline and strikethrough use simple Markdown marks.
- You can search all notes, and find and replace in one.
- Deleted notes wait in The Void, where you can bring them back until it is emptied.
- Notes are set in JetBrains Mono. In Settings, Appearance you can choose SF Mono, the Mac's own proportional font or Menlo instead, and one of five text sizes.

### Pictures

Paste a picture or drop one on a note, and it stays there on a line of its own. PNG, JPEG, HEIC, TIFF, WebP and still GIF work, but animated GIFs don't.

- Click a picture to select it. Space or a double-click opens it large in Quick Look, and Backspace deletes it.
- Right-click it to open, copy, cut or delete it, or to get the text in it. "Get Text from Picture" is in the Edit menu too, and puts the text below the picture. Your Mac does the reading.
- If you would rather have only the text, choose "Turn it into text" in Settings, Editor. Command-Shift-V does the other one of the two for a single paste.
- Bloodnote writes every picture anew, without the place, the camera and other private facts in the original. A picture over 4096 pixels wide or high is made smaller.
- Markdown exports put the pictures in a folder beside the file, and PDF exports show them. Plain text, Apple Notes, Obsidian and Bear get the word `[Picture]` instead.

### With the rest of your Mac

- **Dock and menu bar:** Bloodnote starts in both. In Settings, General you can choose one, neither, or a note that drops down from the menu bar icon. Click the icon to show or hide the note, or right-click it for a menu.
- **Export:** the File menu saves a note as plain text, Markdown or PDF, or sends it to Apple Notes, Obsidian or Bear. Answers and totals are included. **Sending to those three apps hasn't been tried with the real apps yet.**
- **AutoPaste:** type `paste` and Return, and whatever you copy next is added to the note. `paste(, )` puts a comma between the copies instead of a new line. Esc stops it. Copies that a password manager marks as secret are skipped, but a password from an app that doesn't mark it lands in the note.
- **Open at login:** a switch in Settings, General.

### Links from other apps

Raycast, Shortcuts, a script or a web page can open these:

| Link | What it does |
|---|---|
| `bloodnote://` | Shows Bloodnote |
| `bloodnote://x-callback-url/createNote?content=Hello` | Makes a note |
| `bloodnote://x-callback-url/appendToCurrent?content=Hello` | Adds a line to the note you have open |
| `bloodnote://x-callback-url/overwriteCurrent?content=Hello` | Replaces the text of that note, after asking you |
| `bloodnote://x-callback-url/search?searchTerm=milk` | Opens the search |
| `bloodnote://x-callback-url/promoteAndOpen?noteId=12` | Moves a note to the front and opens it |
| `bloodnote://x-callback-url/togglePin` | Pins or unpins the window |
| `bloodnote://x-callback-url/hotkey` | Shows or hides Bloodnote |
| `bloodnote://x-callback-url/reloadDB` | Saves what you typed, then reads the notes file again |

Write spaces and other special characters the way web addresses do, such as `%20` for a space.

A search can hand the notes it finds, with their ids, to another app: add `&x-success=` and that app's address. Bloodnote asks you first and names the app. Only Raycast, Alfred, Shortcuts, Obsidian and Bear can get notes this way.

A link can bring at most 100,000 bytes of text. Ten links a minute can add text or ask a question, and the rest are ignored.

## Shortcuts

| Keys | Does |
|---|---|
| Option-A | Shows or hides Bloodnote from any app |
| Command-N | Starts a new note |
| Command-[ and Command-] | Goes to the previous or next note |
| Command-1 | Goes to the newest note |
| Command-Shift-1 | Moves this note to the front |
| Command-D | Deletes this note |
| Command-F | Searches all notes |
| Command-Shift-F | Finds and replaces in this note |
| Command-Shift-K | Checks off a line |
| Command-Shift-M | Changes a line between checkbox, bullet and number |
| Command-B, Command-I, Command-U | Bold, italic, underline |
| Command-Shift-X | Strikethrough |
| Command-Shift-H | Changes the heading level |
| Command-/ | Comments a line out |
| Option-Up and Option-Down | Moves a line |
| Command-Shift-V | Pastes without changing the text. Gets the text from a picture. |
| Space, with a picture selected | Opens the picture large |
| Tab, in front of an answer | Goes past the answer |
| Command-click, or Command-Return | Opens a link |
| Command-plus and Command-minus | Makes the text bigger or smaller |
| Command-P | Keeps the window above others |
| Command-W | Closes the window. Option-A brings it back. |

You can change Option-A in Settings.

## Your notes and the network

Your notes and their pictures are in one SQLite file on your Mac, in `~/Library/Application Support/Bloodnote`. Bloodnote doesn't make backups, so copy that folder if you need one. They aren't encrypted by Bloodnote.

The only thing Bloodnote itself asks the network for is exchange rates, for currencies in `math` notes. They come from the free [exchange-api](https://github.com/fawazahmed0/exchange-api). The request doesn't contain anything from your notes. There is no account, no sync, no tracking and no update check. When you open a link, your browser does what it always does. When you send a note to another app, that app may sync it or send it on.

To remove everything, delete the app and that folder.

## Size and memory

Measured on 30 December 2026 with a build of 0.1.1 from shortly before its release, on a MacBook Pro with an M4 Pro and macOS 26.7.5.

| | Bloodnote 0.1.1 |
|---|---|
| Download | 3.7 MB |
| Installed | 6.5 MB |
| Memory when idle | 43 MB |

Memory is the "Footprint" that macOS reports, with one empty note on screen and a minute after starting. It peaked at 215 MB while starting.

## Themes

![All 14 themes side by side](assets/themes.png)

Bloodnote comes with 14 themes, seven dark and seven light. Bloodnote Dark and Bloodnote Light are the defaults. A theme is a JSON file with a name and colours, and [`themes/README.md`](themes/README.md) explains each field. To make your own:

1. Copy the file in [`themes/`](themes) that is closest to what you want, and change its name and colours. `python3 assets/check_themes.py my-theme.json` tells you if a field is missing or a colour is hard to read.
2. In Settings, Appearance, open your theme folder and put the file there.
3. Reload the themes in the same place, then choose yours.

## Known limits

- It runs only on Macs with Apple silicon.
- Notes don't sync between Macs, and there is no iPhone or iPad app.
- Sending notes to Apple Notes, Obsidian and Bear hasn't been tried with the real apps.
- An animated GIF can't be put in a note.
- The notes file doesn't get smaller when you delete pictures. Bloodnote uses the space again for new ones.
- It has no slotted notes, split screen, automatic backups or extensions.
- Apple hasn't checked the app.
- Blood itself is at an early stage and still changing.

## Build it yourself

You need a Mac with Apple silicon, macOS 15 or later, Xcode 16.3 or later, and [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30). Older versions of Xcode have a compiler that [Blood can't link with](https://github.com/anomalyco/blood/issues/1926).

If you have another version of Blood, it switches to 0.0.30 by itself in this folder, and asks before it downloads it. `tools/bundle.sh` downloads it without asking, unless you set `BLOOD_TOOLCHAIN_AUTO=0`. Your default version stays as it is.

```sh
git clone https://github.com/bharathvaj-ganesan/bloodnote
cd bloodnote
blood pkg fetch    # once, for Blood's own packages
blood test
tools/bundle.sh    # makes build/Bloodnote.app
```

An app you build yourself opens without the steps above.

`tools/test-install.sh` tests the install script against made-up releases on your Mac, and leaves your own Bloodnote alone.

`tools/release.sh` makes the zip, its checksum and the release notes, and shows what it would publish. The version is in `tools/VERSION`. If you have an Apple Developer ID, the top of `tools/bundle.sh` says how to sign with it.

## License

[MIT](LICENSE). The app also contains other people's work, listed in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). The full license texts are in [`licenses/`](licenses), and inside the app.

Bloodnote is independent. It is not affiliated with Antinote, or with the makers of Blood.

## Thanks

To [Antinote](https://antinote.io) for the idea and for the design that Bloodnote follows. And to Anomaly for Blood and its window toolkit.

Made by [Bharathvaj Ganesan](https://bharathvaj.com).
