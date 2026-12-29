# 0007: Treat links and note text as untrusted

- **Status:** Accepted (project default, open to change)
- **Date:** 30 December 2026
- **Decided by:** Project, in the Mac bridge

## Context

Other apps can control Bloodnote with `bloodnote://` links, as they can Antinote with its own. Any web page can open such a link too. Notes also hold text pasted from anywhere, and exporting puts that text into addresses, HTML and requests to other apps.

## Decision

- **Links:** a link is refused unless it is exactly one of the known forms. A repeated parameter, a control character or a `#` refuses it.
- **Ask first:** the app must ask before a link overwrites a note, and before a search sends notes to another app through a callback. The bridge marks these; the app shows the question, and names the app that would get the notes.
- **Callbacks:** found notes may go only to Raycast, Alfred, Shortcuts, Obsidian or Bear, known by their schemes. Every other scheme is refused, and so is a callback that holds an `x-success`, `x-error` or `x-cancel` of its own, because the app could pass the notes on to that address.
- **Limits:** a link may bring at most 100,000 bytes of text. Ten links a minute may add text or ask a question; the rest are ignored.
- **Note text stays text:** it is percent-encoded in addresses and escaped in HTML. Apple Notes gets typed values, never a script.
- **Links in notes:** the bridge's check for them, `web_link`, accepts only `http` and `https`.

The question, the list of apps and the limits arrive with pull request [#10](https://github.com/bharathvaj-ganesan/bloodnote/pull/10). Its record 0025 describes them. Until it is merged, `main` has only the bridge's older check, which refuses a list of schemes.

The code is in [`mac/url_action.blood`](../mac/url_action.blood) and [`mac/export.blood`](../mac/export.blood). The rules for each link are in [`mac/README.md`](../mac/README.md).

## Options considered

- **Do whatever a link asks:** Antinote's manual mentions no confirmation. A web page could then replace a note or collect others.
- **Ask before every link:** safest, but it would spoil the scripts these links are for.
- **A list of refused schemes:** lets more apps work, but would always miss some that can carry notes off the Mac, such as `ftp` or `mailto`.
- **No links:** nothing to attack, but part of the UX would be missing.

## Consequences

- A script that overwrites notes, or searches with a callback, can't run unattended.
- Links that don't ask can still annoy. A web page can add text up to the limit, and can pin the window or show and hide it as often as it likes. A real script that adds more than ten notes a minute loses the rest.
- We don't control what the receiving app does with the notes. It may sync them or send them on.
- The list allows schemes, not apps. Another app on the Mac can claim the scheme `raycast`, for example. It would then get the notes, while the question still says Raycast.
- Any other app needs a change to the code before it can get search results.
- The bridge doesn't report which app sent a link, so the question can't say.
- The app must save unsaved typing before it obeys `reloadDB`, or that typing is lost.
