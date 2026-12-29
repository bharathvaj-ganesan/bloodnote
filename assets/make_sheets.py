#!/usr/bin/env python3
"""Draws themes.png (a sample note in every theme) and icon-sheet.png (the icon ideas and the
chosen icon at small sizes).

    python3 assets/make_sheets.py

Needs rsvg-convert (brew install librsvg) and Menlo, which macOS has. No Python packages.
"""
import base64, json, pathlib, re, subprocess
from xml.sax.saxutils import escape

HERE = pathlib.Path(__file__).resolve().parent
THEMES = HERE.parent / "themes"
MONO = "font-family='Menlo' font-size='14'"
SANS = "font-family='Helvetica Neue'"
CH, LINE = 8.43, 23  # Menlo's advance at 14 px, and a ruled line


def png(svg_path, px):
    data = subprocess.run(["rsvg-convert", "-w", str(px), "-h", str(px), str(svg_path)],
                          check=True, capture_output=True).stdout
    return "data:image/png;base64," + base64.b64encode(data).decode()


def write(svg, out, width):
    subprocess.run(["rsvg-convert", "-w", str(width), "-o", str(HERE / out)],
                   input=svg.encode(), check=True)


def inner(path):
    text = path.read_text()
    box = [float(v) for v in re.search(r'viewBox="([^"]+)"', text)[1].split()]
    return re.sub(r"</?svg[^>]*>", "", text), box


def note(t, x, y, w, h):
    """One note card. Lines are lists of (words, field)."""
    rows = [
        [("math", "keyword")],
        [],
        [("nights", "variable"), (":", "operator"), (" 3", "text")],
        [("pints a night", "variable"), (":", "operator"), (" 1.5", "text")],
        [("nights", "variable"), (" * ", "operator"), ("pints a night", "variable"), (" = ", "operator"), ("4.50", "result")],
        [("12 km to miles", "text"), (" = ", "operator"), ("7.46 miles", "result")],
        [],
        [("   buy ", "text"), ("fresh gauze", "text")],
        [("   ", "text"), ("feed the leeches", "dimmed")],
        [],
        [("blood-lang.org", "link"), (" is worth a read", "text")],
    ]
    left, top = x + 34, y + 44
    o = [f"<rect x='{x}' y='{y}' width='{w}' height='{h}' rx='14' fill='{t['card']}'/>"]
    for i in range(13):  # ruled paper
        ly = top + i * LINE + 6
        if ly < y + h - 14:
            o.append(f"<path d='M{x + 18} {ly}H{x + w - 18}' stroke='{t['paper']}'/>")
    sx = left + 7 * CH
    o.append(f"<rect x='{sx:.1f}' y='{top + 7 * LINE - 14}' width='{11 * CH:.1f}' height='19' rx='2' fill='{t['selection']}'/>")
    for i, row in enumerate(rows):
        col = 0
        for words, field in row:
            # each word is placed on the character grid, so runs meet exactly
            for m in re.finditer(r"\S+", words):
                o.append(f"<text x='{left + (col + m.start()) * CH:.1f}' y='{top + i * LINE}' {MONO} fill='{t[field]}'>{escape(m[0])}</text>")
            if field == "link":
                o.append(f"<path d='M{left} {top + i * LINE + 3}h{len(words) * CH:.1f}' stroke='{t['link']}' stroke-opacity='.6'/>")
            if field == "dimmed":
                o.append(f"<path d='M{left + col * CH:.1f} {top + i * LINE - 4.5}h{len(words) * CH:.1f}' stroke='{t['dimmed']}'/>")
            col += len(words)
    cy = top + 7 * LINE - 11
    o.append(f"<rect x='{left + 1}' y='{cy}' width='13' height='13' rx='3' fill='none' stroke='{t['checkbox']}' stroke-width='1.5'/>")
    cy += LINE
    o.append(f"<rect x='{left + .25}' y='{cy - .75}' width='14.5' height='14.5' rx='3.5' fill='{t['checkbox']}'/>"
             f"<path d='M{left + 4} {cy + 6.8}l2.6 2.6 4.6-5.4' fill='none' stroke='{t['card']}' stroke-width='1.7' stroke-linecap='round' stroke-linejoin='round'/>")
    o.append(f"<rect x='{left + 31 * CH - 4:.1f}' y='{top + 10 * LINE - 14}' width='2' height='19' fill='{t['caret']}'/>")
    o.append(f"<rect x='{x + w - 11}' y='{y + 44}' width='5' height='92' rx='2.5' fill='{t['scrollbar']}'/>")
    o.append(f"<rect x='{x + w - 34}' y='{y + 20}' width='12' height='12' rx='6' fill='{t['accent']}'/>")
    return "".join(o)


def themes_sheet():
    all_ = {p.stem: json.loads(p.read_text()) for p in THEMES.glob("*.json")}
    first = ["bloodnote-dark", "bloodnote-light"]
    kinds = [[k for k in sorted(all_) if k not in first and all_[k]["appearance"] == a] for a in ("dark", "light")]
    rows = [[None, *first]] + [kinds[a][i:i + 4] for a in (0, 1) for i in range(0, len(kinds[a]), 4)]
    # two defaults beside the title, then dark, then light, four to a row
    w, h, gap, cap = 366, 306, 34, 40
    flat = [k for r in rows[1:] for k in r]
    cells = [(2, 0, first[0]), (3, 0, first[1])] + [(i % 4, 1 + i // 4, k) for i, k in enumerate(flat)]
    W = gap + 4 * (w + gap)
    H = gap + max(r + 1 for _, r, _ in cells) * (h + cap + gap)
    body, box = inner(HERE / "wordmark.svg")
    o = [f"<rect width='{W}' height='{H}' fill='#CBBBB3'/>",
         f"<g transform='translate({gap - 4} {gap + 92}) scale({560 / box[2]:.4f})'>{body}</g>",
         f"<text x='{gap + 4}' y='{gap + 238}' {SANS} font-size='21' fill='#2A1213'>{len(all_)} themes. The two on the right are the defaults.</text>"]
    for c, r, k in cells:
        x, y = gap + c * (w + gap), gap + r * (h + cap + gap)
        o.append(note(all_[k], x, y, w, h))
        o.append(f"<text x='{x + 4}' y='{y + h + 27}' {SANS} font-size='17' font-weight='500' fill='#2A1213'>{escape(all_[k]['name'])}</text>")
        o.append(f"<text x='{x + w - 4}' y='{y + h + 27}' {SANS} font-size='15' text-anchor='end' fill='#5A3E3B'>{all_[k]['appearance']}</text>")
    write(f"<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 {W} {H}'>{''.join(o)}</svg>", "themes.png", W * 2)


def icon_sheet():
    ideas = [("Belly is a card", "a-vessel"), ("Cut out of a card", "b-cut"), ("Card running down", "c-drip"),
             ("Card on its corner", "d-turned"), ("Drop on a card", "e-stamp"), ("Red on paper", "f1-paper"),
             ("Paper on red", "f2-red"), ("Chosen", None)]
    sizes, rowh, half = (160, 64, 32, 16), 178, 510
    W, H = 190 + 2 * half, 24 + rowh * len(ideas) + 24
    o = [f"<rect width='{W}' height='{H}' fill='#FFFFFF'/><rect x='190' width='{half}' height='{H}' fill='#ECECEC'/>"
         f"<rect x='{190 + half}' width='{half}' height='{H}' fill='#1E1E1E'/>"]
    for i, (label, name) in enumerate(ideas):
        y = 24 + i * rowh
        weight = 400 if name else 700
        o.append(f"<text x='22' y='{y + 94}' {SANS} font-size='16' font-weight='{weight}' fill='#2A1213'>{label}</text>")
        for side in (0, 1):
            x = 190 + side * half + 20
            for s in sizes:
                source = HERE / "concepts" / f"{name}.svg" if name else HERE / ("icon.svg" if s > 32 else "icon-small.svg")
                o.append(f"<image x='{x}' y='{y + (rowh - s) // 2}' width='{s}' height='{s}' href='{png(source, s)}'/>")
                x += s + 18
            source = HERE / "concepts" / f"{name}.svg" if name else HERE / "icon-small.svg"
            # 16 px again, enlarged so the pixels show
            o.append(f"<image x='{x}' y='{y + 25}' width='128' height='128' style='image-rendering:pixelated' href='{png(source, 16)}'/>")
    write(f"<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 {W} {H}'>{''.join(o)}</svg>", "icon-sheet.png", W)


if __name__ == "__main__":
    themes_sheet()
    icon_sheet()
