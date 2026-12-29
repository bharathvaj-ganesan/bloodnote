# 0011: A static website in `docs/`

- **Status:** Accepted. The details are project defaults, open to change.
- **Date:** 30 December 2026
- **Decided by:** Owner (a site like antinote.io, hosted from the repository); project (the rest)

## Context

The owner asked for a website like [antinote.io](https://antinote.io/), hosted from this repository. It needs to show the app, offer the download and hold the manual.

## Decision

Write the site as plain HTML, CSS and JavaScript in `docs/`, and let GitHub Pages serve that folder from `main`. There is no build step and no framework.

The pages load nothing from other sites and have no trackers. Fonts are stored in the repository with their licence. The feature cards are small web versions of the app's features, and the page says so.

The site is in pull request [#4](https://github.com/bharathvaj-ganesan/bloodnote/pull/4). GitHub Pages isn't turned on; the owner decides when it is.

## Options considered

- **A site generator or framework:** would share headers and footers between pages, but adds tools to install and update for a few pages.
- **A separate repository:** keeps the app's history smaller, but the site and app would drift apart more easily.
- **Hosting somewhere else:** gives more control, but the owner asked for the repository.

## Consequences

- What is in the folder is what people get, and anyone can edit it.
- Merging to `main` publishes the site once Pages is on. There is no preview unless someone runs it locally.
- Everything in `docs/` is public website, so documents like these need another folder.
- The feature cards do sums and conversions in their own JavaScript. That is a second version of the engine, and its answers can come to differ from the app's.
- The icon, wordmark and theme colours are copies of the brand files. A change there has to be repeated here.
- We can't count visitors. GitHub, as the host, still sees their requests.
- The manual describes the app in words of its own. Someone has to compare it with the app before the site goes live, and again whenever the app changes.
