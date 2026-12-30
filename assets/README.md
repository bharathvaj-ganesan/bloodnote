# Brand files

| File | Use |
|---|---|
| `icon.svg`, `icon-1024.png` | App icon |
| `icon-small.svg` | The icon redrawn for 32 px and below |
| `AppIcon.icns` | The app bundle's icon, 16 to 1024 px |
| `favicon.svg` | Browser tab |
| `menubar.svg`, `menubarTemplate.png`, `menubarTemplate@2x.png` | Menu bar, one colour, 18 pt. Load as a template image so macOS colours it |
| `wordmark.svg` / `wordmark-dark.svg` | The name, for light / dark backgrounds |
| `themes.png` | A sample note in every theme |
| `fonts/` | JetBrains Mono, the font of notes, cut down by `make_fonts.sh`, with its licence |
| `icon-sheet.png`, `concepts/` | The icon ideas that were tried |

The mark is a square note card standing on one corner: three corners are soft, the top one is sharp, and that makes a drop. The two bars are its writing.

Rebuild with `make_icon.py`, `make_wordmark.py` and `make_sheets.py`; each file says what it needs. `check_themes.py` checks `themes/`.

The wordmark is outlined from [Bricolage Grotesque](https://github.com/ateliertriay/bricolage) Bold, under the SIL Open Font License 1.1, with the second o's hole redrawn as a drop. The font itself is not included.
