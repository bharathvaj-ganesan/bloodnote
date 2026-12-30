# 0026: JetBrains Mono in notes, and a choice of four fonts

- Status: accepted
- Date: 2026-12-30
- Decided by: the owner (larger, better type; a choice in Settings); the author of this change (which font, and the sizes)

## Context

Notes were set in Menlo at 13 points. On a Retina screen at arm's length that was small, a line cut through the pale text of checked items, and the boxes were heavier than the letters. Measures were multiples of Menlo's, written into the view, so another font would have stood wrong everywhere.

## Decision

- Notes are set in JetBrains Mono at 15 points, in rows of 24; list items are 30 apart. The app ships four faces of the cut without ligatures, reduced to European letters and common symbols (190 KB, about 105 KB in the download). macOS adds Japanese, emoji and the rest.
- Settings offers JetBrains Mono, SF Mono, the system's proportional font and Menlo ("Classic"). The last three are asked of macOS by name and never copied.
- `src/typeface.blood` reads a font's proportions from the font. `Metrics` in `src/layout.blood` works out from them where letters, box, strike and caret stand, and the view only draws there.
- Sizes are 12, 13, 15, 17 and 19 points. A size chosen in 0.1.0 stays as large as it was, except that 11 becomes 12.

## Options considered

The app drew the same list and the same calculation, light and dark, in each of these at 15 points.

- **SF Mono as the default.** Nothing to ship and at home on a Mac, but lighter and wider: at arm's length its words fall apart sooner. It is the second choice in Settings.
- **IBM Plex Mono.** Handsome, but its thin strokes fade on the dark card, and its licence reserves the name, so a reduced copy would need another one.
- **Commit Mono.** Close to SF Mono, without a clear gain.
- **San Francisco.** The easiest to read in sentences, but amounts below each other no longer line up. It is in Settings for people who write more than they calculate.
- **Menlo, only larger.** Its punctuation is heavy and its shapes are dated next to the others.

## Consequences

- Lines hold fewer characters, so a new window is 360 by 412 points instead of 326 by 373. A window somebody has moved or resized keeps its size.
- The proportional font needs the width of every character, and of pairs that stand closer. Layout stays pure: it lists what it lacks, `main` measures that and lays out again.
- The fonts in the app are one more thing to update. If their file is missing, notes fall back to Menlo.
- Film and website pictures made before this show Menlo.
