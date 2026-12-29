# 0007: Treat links and note text as untrusted

- **Status:** Accepted (project default, open to change)
- **Date:** 30 December 2026
- **Decided by:** Project, in the Mac bridge

## Context

Other apps can control Bloodnote with `bloodnote://` links, as they can Antinote with its own. Any web page can open such a link too. Notes also hold text pasted from anywhere, and exporting puts that text into addresses, HTML and requests to other apps.

## Decision

- **Links:** a link is refused unless it is exactly one of the known forms. A repeated parameter, a control character or a `#` refuses it.
- **Ask first:** the app must ask before a link overwrites a note, and before a search sends notes to another app through a callback. The bridge marks these; showing the question is the app's job, and the app doesn't do it yet.
- **Callbacks:** a callback to an `http` or `https` address or to `bloodnote://` is refused, as are schemes such as `file` and `javascript`.
- **Note text stays text:** it is percent-encoded in addresses and escaped in HTML. Apple Notes gets typed values, never a script.
- **Links in notes:** the bridge's check for them, `web_link`, accepts only `http` and `https`.

The code is in [`mac/url_action.blood`](../mac/url_action.blood) and [`mac/export.blood`](../mac/export.blood). The rules for each link are in [`mac/README.md`](../mac/README.md).

## Options considered

- **Do whatever a link asks:** Antinote's manual mentions no confirmation. A web page could then replace a note or collect others.
- **Ask before every link:** safest, but it would spoil the scripts these links are for.
- **No links:** nothing to attack, but part of the UX would be missing.

## Consequences

- A script that overwrites notes, or searches with a callback, can't run unattended.
- Links that don't ask can still annoy. A web page can create notes, add text to the open one, pin the window or show and hide it, over and over. There is no limit on how often.
- Callbacks are checked against a list of forbidden schemes. Schemes that aren't on it and can also reach other computers, such as `ftp`, `smb` and `mailto`, are accepted today. The person is still asked first, so the question must show where the notes go. A shorter list of allowed schemes would be stricter.
- The bridge doesn't report which app sent a link, so the question can't say.
- The app must save unsaved typing before it obeys `reloadDB`, or that typing is lost.
