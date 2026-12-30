# 0014: Install with one line in Terminal

- **Status:** Accepted. The details are project defaults, open to change.
- **Date:** 30 December 2026
- **Decided by:** Owner (an installer like BloodQL's); project (the details)

## Context

[0010](0010-ad-hoc-signed-github-releases.md) gives out a zip that isn't signed with an Apple developer certificate. People download it, move the app and allow it in System Settings, again for every version. The app doesn't look for updates.

The owner asked for an installer like [BloodQL's](https://github.com/UrosNikolic/bloodql): one line in Terminal that installs the app and also updates it.

## Decision

Keep a shell script in `docs/install.sh`, which the website serves. It downloads the zip and its checksum from the latest GitHub release, compares them, checks the app's signature and bundle id, and puts the app into `/Applications`, or `~/Applications` if the first can't be written.

It asks for no password and doesn't change settings, shell profiles or file attributes. It replaces only an app with Bloodnote's bundle id, puts the earlier one back if the last step fails, never ends a running app and never touches the notes.

The line comes first in the README and beside the download on the website. Everywhere it appears, a link to the script's source and a plain statement that Apple hasn't checked the app are close by. The zip stays as the second way.

## Options considered

- **A Developer ID and notarisation:** still the best upgrade, because Apple would check every release. It needs a paid account.
- **Only the zip:** macOS then asks before the first open, but every update repeats the steps, so people are likely to stay on old versions.
- **Homebrew:** many people know it, but not everybody has it. The template from 0010 can still become a tap.
- **An updater inside the app:** it would have to ask the network about versions, which [0006](0006-notes-stay-on-the-mac.md) rules out.

## Consequences

- Installing and updating are the same line, and nobody has to unpack or move anything.
- Files that `curl` downloads aren't marked as coming from the internet, so macOS doesn't ask before the first open. People lose that moment to think, so the text beside the line has to say it.
- People run code from our website. Whoever can change `main` can change what the line does for everyone who runs it next, without a new release.
- The checksum sits in the same release as the zip. It catches a damaged download, not a compromised GitHub account.
- A Mac managed by work or school may refuse the app however it was installed. The script doesn't try to change that.
- The script depends on the names of the release files and on where `releases/latest` leads. If either changes, `docs/install.sh` has to change with it.
- `tools/test-install.sh` covers updates and failures with made-up releases. It can't tell whether GitHub still answers the same way.
