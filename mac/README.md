# bloodnote_mac

The macOS features that Bloodnote needs and Blood's own packages don't have, behind one Blood service, `bloodnote_mac.Host`. One Objective-C file, `shim/bloodnote_mac.m`, does the talking to macOS. What can be pure is plain Blood with tests: reading `bloodnote://` URLs, building export URLs, escaping, and working out where a note drops down.

Written for Blood 0.0.25 on Apple Silicon, macOS 15 or later.

## What Blood already has

Checked at v0.0.25. Use these; they aren't repeated here.

| Need | Use |
|---|---|
| Global hotkey | `ui.WindowHost.register_hotkey` |
| Save and open dialogs, reveal in Finder, notifications | `ui.desktop.save_file`, `open_files`, `reveal_file`, `notify` |
| Translucent window | `ui.WindowHost.set_glass`: Liquid Glass on macOS 26, a blurred background before |
| Window over full-screen apps, on every Space | `ui.app.WindowKind.FloatingPanel` |
| Pin on top, move, light or dark title bar | `set_window_level`, `set_panel_origin`, `set_theme` |
| Hide the Dock icon | `set_dock_icon_visible`. Use `place` instead: it also works before the first window opens |
| Open a web or mail link | `ui.desktop.open_url`. It waits for macOS and accepts `mailto:`. `web_link` with `Host.open_url` doesn't |

`ui` has no image drops, so they are here, with text recognition.

## Use

In the app's `package.blood`:

```blood
Dep { name: "bloodnote_mac", allow_ffi: true }
```

A whole program. It was built and run as it stands here:

```blood
namespace sample

@derive(Copy, Eq) enum Msg { Mac }
struct State { fd: i32, text: str = "" }

/// `Msg.Mac` means that the bridge has something. Take all of it.
fn on_mac(mut s: State, mut cmds: ui.Cmds<Msg>) needs { bloodnote_mac.Host } {
    while bloodnote_mac.Host.next_event() is .Some(event) {
        match event {
            .Finished { result: .Ok(.Text { text }), .. } => s.text = text
            .Finished { result: .Err(e), .. } => s.text = "$e"
            .UrlOpened(action) if action.confirm() is .None => s.text = "$action"
            .UrlOpened(_) => s.text = "ask the person first"
            _ => ()
        }
        dbg(s.text.clone())
        cmds.quit()
    }
}

pub fn main() -> u8 {
    provide { ui.WindowHost, bloodnote_mac.Sys, bloodnote_mac.Host.Live } {
        let fd = bloodnote_mac.Host.start() catch { _ => return 1 }
        defer bloodnote_mac.Host.stop()
        let _ = bloodnote_mac.Host.recognize_file("/nowhere.png") catch { _ => return 1 }
        let r = ui.app.Runner.open<u8, Msg>()
        defer r.close()
        let s = State { fd }
        while r.next(mut s,
            { s, mut sh => {
                sh.window(1, "Sample", 320.0, 200.0)
                sh.fd(s.fd, .Mac)
            } },
            { _id, s, mut v => v.text("t", s.text, ui.StyleId.none()) },
            { mut s, move _msg, mut cmds => on_mac(mut s, mut cmds) },
        ) {}
        0
    }
}
```

- Call `Host.start` first in `main`, before the first window opens. Otherwise the URL that started the app is lost.
- Call everything from the main thread.
- A slow call returns a `Job` at once. Its outcome comes later as `Event.Finished { job, result }`, where `result` is an `Output` or an `Error`. In the demo such a call took 3 to 5 microseconds, while reading a picture took 60 to 370 milliseconds in the background.
- Quick calls fail directly with an `Error`. Nothing fails silently.
- In tests and headless runs, `provide { bloodnote_mac.Host.Off }`: no events, and every call fails `Unsupported`.

## API

### Text from images

| Call | Gives |
|---|---|
| `Host.recognize_file(path)` | `Output.Text` |
| `Host.recognize_clipboard(CLIPBOARD)` | the same, for the clipboard's image or a copied image file |
| `Host.recognize_bytes(bytes)` | the same, for an image in memory |
| `Host.accept_image_drops(as_text)` | `ImageOver`, `ImageLeft`, `ImageDropped { job, x, y, more }` for each file, then the job's outcome: the text, or without `as_text` a picture |

Apple Vision reads the image on this Mac. PNG, JPEG, HEIC, TIFF, WebP and still GIF. At most 100 MB and 100 megapixels. An image without text gives `Error.NoText`.

Call `accept_image_drops` again after opening another window. A drop of the floating screenshot thumbnail is a promised file, which is handled too.

### Pictures and the clipboard

| Call | Gives |
|---|---|
| `Host.import_file(path)`, `import_clipboard(board, index)` | `Output.Picture`: a new PNG or JPEG, upright, in sRGB, at most 4096 pixels a side, without the original's metadata, and a name worked out from its bytes |
| `Host.pixels(bytes, w, h)` | `Output.Pixels`, for `ui.WindowHost.image` |
| `Host.import_file_now`, `pixels_now` | the same at once, for running without a window |
| `Host.show_picture(bytes, name, quiet)` | Quick Look, with a file in a private temporary folder that goes when the panel closes |
| `Host.popup(titles)` | a menu at the pointer; waits for the choice |
| `Host.clipboard(board)` | its text, whether it has an image, how many image files, and its change count |
| `Host.copy_text(board, text)`, `copy_picture(board, bytes)` | the change count, by which the app knows its own copy again |

Imports run one after the other, so that several pictures arrive in order and only one large one is in memory.

### Dock and menu bar

`place(placement, image, tooltip, menu)` moves the app in one call.

| `Placement` | Dock | Menu bar item | What the app does on a click |
|---|---|---|---|
| `DockOnly` | yes | no | |
| `PseudoMenuBar` | no | yes | shows or hides its window |
| `DockAndPseudoMenuBar` | yes | yes | shows or hides its window |
| `MenuBar` | no | yes | drops a note down (`drops_down()` is true) |
| `Nothing` | no | no | |

- The image is `StatusImage.Bytes` (PNG or PDF, drawn 18 points high) or `StatusImage.Symbol` such as `drop.fill`. Only its shape counts; macOS picks the colour.
- A left click gives `Event.StatusClicked(.Left)`. A right click or Control-click opens the menu, and a choice gives `Event.MenuChosen { id }`.
- `Host.status_frame()` gives the item's place and its screen's usable space. `frame.drop_origin(w, h)` is where a `w` by `h` note belongs, ready for `set_panel_origin`. It fails with `NoWindow` when macOS found no room for the item.
- Unlike Antinote, a change needs no restart.
- Call `place` before the first window opens: `ui` puts every app in the Dock at that moment, and the bridge takes it out again at once.

### AutoPaste

`Host.watch_clipboard(true, CLIPBOARD)` gives `Event.Copied { text }` for what is copied from then on, always plain text. It gives `Event.CopySkipped` for:

- `Secret`: marked concealed, transient or generated by the rules of [nspasteboard.org](https://nspasteboard.org), or by older markers of 1Password, KeeWeb and text expanders. The text isn't read. A password manager that sets no marker can't be recognized;
- `NotText`: images and files;
- `TooLarge`: over 1 MB.

macOS sends no notice of a change, so the bridge looks five times a second while watching is on, and not at all otherwise. Two copies within a fifth of a second count as one. After the app itself copies something, call `Host.skip_clipboard()`.

### Export

| To | Call |
|---|---|
| `.txt`, `.md` | `Host.write_file(path, text)` |
| `.pdf` | `Host.write_pdf(path, note, figures)`: A4, or Letter in the US and Canada, with selectable text, and a picture for each U+FFFC in it |
| Apple Notes | `Host.send_to_apple_notes(note)` |
| Obsidian | `Host.open_url(obsidian_url(note, vault)?)` |
| Bear | `Host.open_url(bear_url(note)?)` |
| Any app with a URL scheme | `Host.open_url(custom_url(template, note, date)?)` with `{CONTENT}`, `{TITLE}` and `{DATE}` |

Ask for the path with `ui.desktop.save_file`, suggesting `file_name(note.title)`.

How note text stays text:

- In a URL everything is percent-encoded except letters, digits and `- . _ ~ ! * ' ( )`, so a note can't end its parameter or start another.
- Apple Notes gets no script. The request is an Apple event with the title and the body as typed values. The body is HTML, and every `& < > " '` in the note is escaped.
- A custom URL is refused for `file:`, `javascript:`, `data:`, `vbscript:`, `applescript:`, `about:` and `bloodnote:`. The scheme can't come from the note.
- A URL over 1 MB is refused with `LinkError.TooLong`. 200,000 characters were tried and arrived whole. What Obsidian and Bear accept is up to them.

`Output.Opened` means that macOS handed the URL over. Neither app reports back whether it made the note.

The first export to Apple Notes makes macOS ask "Bloodnote wants access to control Notes". Until the person answers, only that job waits. After a no, the job fails with `Error.NotPermitted`; the person can change it in System Settings > Privacy & Security > Automation. An unsigned or ad hoc signed app is asked again after every build.

### `bloodnote://` URLs

They arrive as `Event.UrlOpened(action)`, or `Event.UrlRefused(why)`.

| URL | `Action` | `confirm()` |
|---|---|---|
| `bloodnote://` | `Open` | |
| `bloodnote://x-callback-url/createNote?content=` | `CreateNote` | |
| `…/appendToCurrent?content=` | `AppendToCurrent` | |
| `…/overwriteCurrent?content=` | `OverwriteCurrent` | `ReplacesNote` |
| `…/promoteAndOpen?noteId=` | `PromoteAndOpen` | |
| `…/togglePin` | `TogglePin` | |
| `…/hotkey` | `Hotkey` | |
| `…/search?searchTerm=` | `Search` | |
| `…/search?searchTerm=&x-success=` | `Search` | `SharesNotes` |
| `…/reloadDB` | `ReloadDb` | |

**Any web page can open these URLs.** When `confirm()` gives something, the app must ask the person first. A search with a callback hands the text of notes to another app, so it asks too, which Antinote's manual doesn't mention. After a yes, open `search_reply(callback, json)`.

A callback may only go to an app on the list in `url_action.blood`: Raycast, Alfred, Shortcuts, Obsidian and Bear. `callback_app(callback)` names it for the question. Every other scheme is refused, because many of them can carry notes off the Mac, and so is a callback with an `x-success`, `x-error` or `x-cancel` of its own. A link brings at most `MAX_CONTENT_BYTES` (100,000 bytes) of text. The app must limit how often links act.

Choices made where the manual is silent: the answer goes in a parameter called `result`; a parameter given twice, a control character or a `#` refuses the URL; a note id is up to 64 letters, digits and dashes; `+` stays a plus. Before `ReloadDb`, save unsaved typing.

### The rest

- `Host.login_item()` and `Host.set_login_item(on)` give `Output.LoginItem`. `NeedsApproval` means that the person turned it off in System Settings and has to allow it there. This needs an app bundle, and one that stays where it is, such as in Applications.
- `Host.is_dark()` and `Event.AppearanceChanged { dark }`.
- `Host.open_url(web_link(url)?)` opens an `http://` or `https://` link.

## What the app bundle needs

Info.plist:

| Key | Value |
|---|---|
| `CFBundleIdentifier` | `com.bharathvajganesan.bloodnote` |
| `CFBundleURLTypes` | one entry: `CFBundleURLName` the bundle id, `CFBundleURLSchemes` `["bloodnote"]` |
| `NSAppleEventsUsageDescription` | the sentence macOS shows, for instance "Bloodnote makes a note in Apple Notes when you export one there." Without it macOS refuses without asking |
| `LSMinimumSystemVersion` | `15.0` |

[`demo/Info.plist`](demo/Info.plist) is a working example. Recognition, the clipboard and opening at login need no key.

Entitlements: with the hardened runtime, which notarization requires, `com.apple.security.automation.apple-events` set to true. Without the hardened runtime, none. The bridge isn't made for the App Sandbox.

Frameworks: AppKit, CoreServices, CoreText, ImageIO, Quartz, ServiceManagement, UniformTypeIdentifiers and Vision. `package.blood` links them; the app adds nothing.

## Test

Both need a `workspace.blood` in the repository's root that lists `mac` and, for the demo, `mac/demo`:

```sh
blood test mac
mac/demo/run.sh
mac/demo/run.sh --login   # also turns opening at login on and off; macOS may show a notice
```

The demo builds an app in a temporary folder, tries each bridge for real and removes it. A menu bar item shows for a few seconds and its menu opens once, as do a menu at the pointer and Quick Look. It uses clipboards of its own, not the person's. It opens nothing in Notes, Obsidian or Bear: their requests are built and printed, and the Apple Notes request is sent to a test program instead. `KEEP=1` keeps the folder.
