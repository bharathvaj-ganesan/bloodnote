# 0009: Themes are JSON files with a contrast check

- **Status:** Accepted (project default, open to change)
- **Date:** 30 December 2026
- **Decided by:** Project, in the brand part

## Context

Antinote has 14 themes and lets people make their own. The owner asked for a blood theme. A theme that looks good can still be hard to read.

## Decision

A theme is one flat JSON file with 16 required fields: a name, whether it is dark or light, and 14 colours as `#RRGGBB`. The 14 that come with Bloodnote are in [`themes/`](../themes), seven dark and seven light, and the fields are explained in [`themes/README.md`](../themes/README.md).

[`assets/check_themes.py`](../assets/check_themes.py) finds missing or unknown fields, malformed colours, repeated names and low contrast. It asks for 4.5:1 for text, the WCAG AA level, and 3:1 for the caret, checkboxes and controls. Every theme in the folder must pass.

Dimmed text is held to 3:1, which is below AA for text. It is allowed only for items that are checked off, hints and quiet labels, never for something a person has to read.

## Options considered

- **Colours in the code:** the compiler would check them, but nobody could add a theme without building the app.
- **Fewer fields, with the rest computed:** quicker to write, but some computed colours would look wrong.
- **AA for dimmed text as well:** easier to read, but finished items would stand out more.

## Consequences

- Anyone can make a theme with a text editor and check it with Python alone.
- In 13 of the 14 themes, dimmed text is below AA. The lowest is Gauze at 3.36:1; the two defaults have 4.24:1 and 4.45:1. Only Oxblood reaches AA. Some people won't be able to read finished items or hints.
- The check knows colours, not how they are used. If the app shows something important in the dimmed colour, the check still passes.
- Nothing runs the check automatically yet.
- The app must do its own checking when it loads a person's theme, because the file may be broken or unreadable.
- Adding a required field breaks every theme people have made, unless the app fills in a default. The format has no version number.
