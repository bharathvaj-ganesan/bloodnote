# 0006: Notes stay on the Mac

- **Status:** Accepted (project default, open to change)
- **Date:** 30 December 2026
- **Decided by:** Project

## Context

People put things in a scratchpad without thinking, passwords and phone numbers included. Antinote keeps notes locally and [collects no usage data](https://www.cmdnstudios.com/antinote/privacy). It does use the network for more than we plan to: rates, updates, licences, and optional sync and extensions, nearly all with a switch.

## Decision

These are rules the app must keep. It isn't finished, so take them as requirements, not as something verified.

- Notes are kept in a SQLite database on the person's Mac, and nowhere else unless they export them or approve a request from another app.
- The app itself uses the network only to fetch exchange rates. The request contains nothing from a note.
- There are no analytics, crash reports, accounts or update checks.

Opening a link hands it to the browser, and exporting hands a note to the app the person chose. What those do with it is up to them.

## Options considered

- **Anonymous usage numbers or crash reports:** would show what breaks, but people would have to trust us with them.
- **Text files instead of a database:** easy to read elsewhere, but searching, ordering and restoring notes would need an index beside them.
- **No network at all:** the simplest promise, but currency conversion would need rates typed in by hand.

## Consequences

- The promise is short, and people can check it by watching the app's network use.
- We won't hear about crashes unless someone reports them.
- **Without update checks, people won't learn that a new version fixes a security problem.** Nobody has solved this yet.
- There is only one copy unless the person makes a backup. The first app has none of its own.
- The database isn't encrypted by the app. Any program that can read the person's files can read the notes, and backups contain them.
- The rate service ([0033](0033-exchange-rate-service.md)) still sees the person's internet address and when the app asks. Nothing fetches rates yet. How the request is made, and whether people can switch it off as in Antinote, is still open. Blood's own TLS is unaudited ([0001](0001-blood-and-its-ui-package.md)).
- Before the first release, someone must check these rules in the real app, because the website and README repeat them.
