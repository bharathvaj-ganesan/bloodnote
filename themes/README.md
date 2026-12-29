# Themes

A theme is one JSON file with sixteen fields, all of them needed. Copy the one closest to what you want, change the name and the colours, and run the check:

```sh
python3 assets/check_themes.py path/to/my-theme.json
```

It needs only Python 3. Without a file name it checks every theme in this folder; `-v` prints each contrast ratio.

## Fields

```json
{
  "name": "Bloodnote Dark",
  "appearance": "dark",
  "card": "#160B0C",
  "text": "#EFE3DA",
  "keyword": "#FF4D5A",
  "caret": "#FF4D5A",
  "result": "#FF8A5C",
  "variable": "#C98A86",
  "operator": "#E0A9A0",
  "link": "#FF9E9E",
  "dimmed": "#8F6E6B",
  "accent": "#D3122B",
  "selection": "#5A1620",
  "checkbox": "#FF4D5A",
  "paper": "#2C1719",
  "scrollbar": "#5C3236"
}
```

| Field | What it colours | Contrast the check asks for |
|---|---|---|
| `name` | The name people pick; no two themes share one | |
| `appearance` | `dark` or `light`: which system appearance it is for | card darker than text in `dark`, lighter in `light` |
| `card` | The note's background | |
| `text` | What you write | 4.5 on `card` and on `selection` |
| `keyword` | A keyword on the first line, such as `math` or `list` | 4.5 |
| `caret` | The insertion point | 3 |
| `result` | Answers to sums, conversions and totals | 4.5 |
| `variable` | Names given a value, where set and where used | 4.5 |
| `operator` | `+ - * / =` and the colon after a variable | 4.5 |
| `link` | Links | 4.5 |
| `dimmed` | Checked-off items, hints, quiet labels | 3 |
| `accent` | Buttons, switches, the timer and other controls | 3 |
| `selection` | Behind selected text | 1.2 |
| `checkbox` | A checkbox's outline, and its fill when checked | 3 |
| `paper` | Lines, dots or grid of the paper | 1.05 |
| `scrollbar` | The scrollbar's thumb | 1.3 |

Colours are `#RRGGBB`: six digits, no transparency, no names. Ratios are WCAG 2 contrast against `card`. 4.5 is AA for text and 3 is AA for controls. `dimmed` may go below AA for text, because it marks what is done or secondary, so don't use it for anything a person must read. The last floors (1.05 to 1.3) only make sure the thing can be seen at all.

## The themes here

`bloodnote-dark` and `bloodnote-light` are the defaults.

| Dark | | Light | |
|---|---|---|---|
| Bat Hour | violet night | Blue Blood | pale blue, royal ink |
| Horseshoe | the crab's copper blood: teal and copper | Blush | full pink |
| Iron | grey steel, rust | Gauze | white, black and one red |
| Leech | pond green | Plasma | straw yellow |
| Oxblood | deep red leather, brass | Scrubs | theatre green |
| Venous | navy, rose | Slide | a stained slide: lilac and magenta |

All of them side by side: [`assets/themes.png`](../assets/themes.png), drawn by `python3 assets/make_sheets.py`.
