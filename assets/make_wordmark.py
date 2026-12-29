#!/usr/bin/env python3
"""Outlines the Bloodnote wordmark into wordmark.svg and wordmark-dark.svg.

Font: Bricolage Grotesque, SIL Open Font License 1.1 (github.com/ateliertriay/bricolage).
The font itself is not in this repository: download the variable TTF from
https://github.com/google/fonts/tree/main/ofl/bricolagegrotesque and pass its path.

    pip install fonttools
    python3 assets/make_wordmark.py path/to/BricolageGrotesque.ttf
"""
import pathlib, sys
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen

HERE = pathlib.Path(__file__).resolve().parent
SIZE, TRACK, PAD = 200, 1.0, 8


def main(path):
    font = instantiateVariableFont(TTFont(path), dict(opsz=96, wdth=100, wght=700))
    glyphs, cmap, scale = font.getGlyphSet(), font.getBestCmap(), SIZE / font["head"].unitsPerEm
    out = SVGPathPen(glyphs, ntos=lambda v: f"{v:.1f}".removesuffix(".0"))
    x, drops, seen, right = PAD, [], 0, 0
    top = PAD + 0.74 * SIZE
    for ch in "Bloodnote":
        name = cmap[ord(ch)]
        pen = TransformPen(out, (scale, 0, 0, -scale, x, top))
        rec = DecomposingRecordingPen(glyphs)
        glyphs[name].draw(rec)
        contours, cur = [], []
        for op in rec.value:
            cur.append(op)
            if op[0] in ("closePath", "endPath"):
                contours.append(cur)
                cur = []
        if ch == "o":
            seen += 1
        if ch == "o" and seen == 2:  # the o before the d holds the drop instead of a counter
            def box(c):
                b = BoundsPen(glyphs)
                for op, args in c:
                    getattr(b, op)(*args)
                return b.bounds
            contours.sort(key=lambda c: box(c)[2] - box(c)[0])
            l, b, r, t = box(contours[0])
            drops.append((x + (l + r) / 2 * scale, top - t * scale, top - b * scale, (r - l) / 2 * scale))
            contours = contours[1:]
        for c in contours:
            for op, args in c:
                getattr(pen, op)(*args)
        bounds = BoundsPen(glyphs)
        glyphs[name].draw(bounds)
        right = x + bounds.bounds[2] * scale
        x += font["hmtx"][name][0] * scale + TRACK
    cx, t, b, w = drops[0]
    r = w * 1.22
    t, cy = t - 5, b + 1 - r
    # Drawn against the letters' direction, so it cuts a hole (letters overlap themselves).
    drop = (f"M{cx:.1f} {t:.1f}C{cx - r * .2:.1f} {t + (cy - t) * .42:.1f} {cx - r:.1f} {cy - r * .62:.1f} {cx - r:.1f} {cy:.1f}"
            f"A{r:.1f} {r:.1f} 0 1 0 {cx + r:.1f} {cy:.1f}C{cx + r:.1f} {cy - r * .62:.1f} {cx + r * .2:.1f} {t + (cy - t) * .42:.1f} {cx:.1f} {t:.1f}Z")
    w, h = round(right + PAD), round(top + PAD + 3)
    for file, ink in (("wordmark.svg", "#2A1213"), ("wordmark-dark.svg", "#EFE3DA")):
        (HERE / file).write_text(
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" role="img" aria-label="Bloodnote">\n'
            f'<path fill="{ink}" d="{out.getCommands()}{drop}"/>\n</svg>\n')


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
