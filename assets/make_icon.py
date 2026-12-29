#!/usr/bin/env python3
"""Draws the Bloodnote icon and builds every size from it.

    python3 assets/make_icon.py

Writes icon.svg, icon-small.svg, favicon.svg and menubar.svg from the shapes below, then
icon-1024.png, AppIcon.icns and the menubar PNGs. Needs rsvg-convert (brew install librsvg)
and macOS's iconutil. No Python packages.
"""
import pathlib, subprocess, sys, tempfile

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE / "concepts"))
from make import squircle  # the continuous corner

# macOS 26 grid: an 824 body in a 1024 canvas, 100 around it.
TILE = squircle(100, 100, 824, 212)


def turned_card(cx, cy, half, tip, stretch=1.0, side=.62, foot=.54):
    """A square card standing on a corner: three corners are full, soft curves, the top one
    is kept sharp (rounded by tip only). That is the drop. side and foot are the curves'
    handle lengths: .5523 is a circle, more is squarer. Written as plain coordinates."""
    c = 2 ** -0.5
    k = .5523
    h = r = half

    def p(x, y):
        return f"{cx + (x + y) * c:.1f} {cy + (y - x) * c * stretch:.1f}"

    q, b, t = r * (1 - side), r * (1 - foot), tip * (1 - k)
    return (f"M{p(h - tip, -h)}C{p(h - t, -h)} {p(h, -h + t)} {p(h, -h + tip)}"
            f"L{p(h, h - r)}C{p(h, h - q)} {p(h - q, h)} {p(h - r, h)}"
            f"L{p(-h + r, h)}C{p(-h + b, h)} {p(-h, h - b)} {p(-h, h - r)}"
            f"L{p(-h, -h + r)}C{p(-h, -h + q)} {p(-h + q, -h)} {p(-h + r, -h)}Z")


def bars(rows, height, fill):
    return "\n".join(
        f'<rect x="{x}" y="{y}" width="{w}" height="{height}" rx="{height / 2:g}" fill="{fill}"/>'
        for x, y, w in rows)


GRADIENTS = """<linearGradient id="tile" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F23A47"/><stop offset=".55" stop-color="#CE1A2E"/><stop offset="1" stop-color="#990A1C"/></linearGradient>
<linearGradient id="paper" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFDFB"/><stop offset="1" stop-color="#F6DFD5"/></linearGradient>"""

DROP = turned_card(512, 548, 232, 22, 1.03)
ICON = f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" role="img" aria-label="Bloodnote">
<defs>
{GRADIENTS}
<linearGradient id="rim" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".55"/><stop offset=".3" stop-color="#fff" stop-opacity=".08"/><stop offset=".75" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#FF8A8A" stop-opacity=".35"/></linearGradient>
<radialGradient id="glow" cx=".5" cy="0" r=".8"><stop offset="0" stop-color="#FF7A7A" stop-opacity=".5"/><stop offset="1" stop-color="#FF7A7A" stop-opacity="0"/></radialGradient>
<filter id="soft" x="-30%" y="-30%" width="160%" height="170%"><feGaussianBlur stdDeviation="22"/></filter>
<filter id="under" x="-10%" y="-10%" width="120%" height="125%"><feGaussianBlur stdDeviation="12"/></filter>
<clipPath id="body"><path d="{TILE}"/></clipPath>
</defs>
<path d="{TILE}" transform="translate(0 10)" fill="#000" fill-opacity=".28" filter="url(#under)"/>
<path d="{TILE}" fill="url(#tile)"/>
<path d="{TILE}" fill="url(#glow)"/>
<g clip-path="url(#body)">
<path d="{DROP}" transform="translate(0 26)" fill="#5A0512" fill-opacity=".55" filter="url(#soft)"/>
<path d="{TILE}" fill="none" stroke="url(#rim)" stroke-width="10"/>
</g>
<path d="{DROP}" fill="url(#paper)"/>
{bars([(376, 506, 272), (376, 598, 172)], 42, "#C4152A")}
</svg>
"""

# 16 and 32 pt: flat, a larger drop, bars on the pixel grid (64 units = 1 px at 16).
SMALL_DROP = turned_card(512, 556, 256, 10, 1.03)
SMALL = f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" role="img" aria-label="Bloodnote">
<defs>
{GRADIENTS}
</defs>
<path d="{TILE}" fill="url(#tile)"/>
<path d="{SMALL_DROP}" fill="#FFF8F3"/>
<path d="M352 512H672V576H352ZM352 640H544V704H352Z" fill="#C4152A"/>
</svg>
"""

# Browser tab: no margin, the tile fills the box.
# Its bars sit on the 16 px grid of that box (51.5 units a pixel).
FAVICON = (SMALL.replace('viewBox="0 0 1024 1024"', 'viewBox="100 100 824 824"')
           .replace("M352 512H672V576H352ZM352 640H544V704H352Z",
                    "M357.5 512H666.5V563.5H357.5ZM357.5 615H563.5V666.5H357.5Z"))

# Menu bar: one colour, the bars are holes. 18 pt canvas.
MENU_DROP = turned_card(9, 9.75, 5.7, .35, 1.03)
MENUBAR = f"""<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 18 18">
<path fill="#000" fill-rule="evenodd" d="{MENU_DROP}M5.5 9H12.5V10H5.5ZM5.5 12H10V13H5.5Z"/>
</svg>
"""


def render(svg, size, out):
    subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), "-o", str(out), str(svg)], check=True)


def main():
    for name, text in (("icon.svg", ICON), ("icon-small.svg", SMALL), ("favicon.svg", FAVICON), ("menubar.svg", MENUBAR)):
        (HERE / name).write_text(text)
    render(HERE / "icon.svg", 1024, HERE / "icon-1024.png")
    render(HERE / "menubar.svg", 18, HERE / "menubarTemplate.png")
    render(HERE / "menubar.svg", 36, HERE / "menubarTemplate@2x.png")
    with tempfile.TemporaryDirectory() as tmp:
        folder = pathlib.Path(tmp) / "AppIcon.iconset"
        folder.mkdir()
        for points in (16, 32, 128, 256, 512):
            for scale in (1, 2):
                px = points * scale
                name = f"icon_{points}x{points}{'@2x' if scale == 2 else ''}.png"
                render(HERE / ("icon-small.svg" if px <= 32 else "icon.svg"), px, folder / name)
        subprocess.run(["iconutil", "-c", "icns", "-o", str(HERE / "AppIcon.icns"), str(folder)], check=True)


if __name__ == "__main__":
    main()
