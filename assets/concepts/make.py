#!/usr/bin/env python3
"""Writes the icon ideas (concepts/*.svg) on the macOS 26 icon tile."""
import math, pathlib
HERE = pathlib.Path(__file__).parent

def squircle(x, y, s, r):
    """A square with macOS-style continuous corners, as path data."""
    k = [1.52866, 1.08849, 0.86841, 0.63149, 0.37282, 0.16906, 0.07491]
    a, b, c, d, e, f, g = [v * r for v in k]
    X, Y = x + s, y + s
    P = lambda *p: " ".join(f"{v:.2f}" for v in p)
    return (f"M{P(x+a,y)} L{P(X-a,y)} C{P(X-b,y,X-c,y,X-d,y+g)} C{P(X-e,y+f,X-f,y+e,X-g,y+d)} C{P(X,y+c,X,y+b,X,y+a)}"
            f" L{P(X,Y-a)} C{P(X,Y-b,X,Y-c,X-g,Y-d)} C{P(X-f,Y-e,X-e,Y-f,X-d,Y-g)} C{P(X-c,Y,X-b,Y,X-a,Y)}"
            f" L{P(x+a,Y)} C{P(x+b,Y,x+c,Y,x+d,Y-g)} C{P(x+e,Y-f,x+f,Y-e,x+g,Y-d)} C{P(x,Y-c,x,Y-b,x,Y-a)}"
            f" L{P(x,y+a)} C{P(x,y+b,x,y+c,x+g,y+d)} C{P(x+f,y+e,x+e,y+f,x+d,y+g)} C{P(x+c,y,x+b,y,x+a,y)}Z")

TILE = squircle(100, 100, 824, 212)
RED = ("#F0303F", "#A30A1E")
DARK = ("#3A1418", "#150809")
PAPER = ("#FFF9F3", "#F3DDD2")

def svg(name, title, tile, body):
    out = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" role="img" aria-label="{title}">
<defs>
<linearGradient id="tile" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{tile[0]}"/><stop offset="1" stop-color="{tile[1]}"/></linearGradient>
<linearGradient id="paper" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{PAPER[0]}"/><stop offset="1" stop-color="{PAPER[1]}"/></linearGradient>
<linearGradient id="red" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FF4D5A"/><stop offset="1" stop-color="#B00E23"/></linearGradient>
</defs>
<path d="{TILE}" fill="url(#tile)"/>
{body}
</svg>
'''
    (HERE / name).write_text(out)

# drop: tip at (cx, top), round belly of radius r centred at cy
def drop(cx, top, cy, r, neck=.42):
    h = cy - top
    return (f"M{cx} {top}C{cx+r*.16:.1f} {top+h*.34:.1f} {cx+r} {cy-r*.78:.1f} {cx+r} {cy}"
            f"A{r} {r} 0 1 1 {cx-r} {cy}C{cx-r} {cy-r*.78:.1f} {cx-r*.16:.1f} {top+h*.34:.1f} {cx} {top}Z")

def lines(x, y, ws, gap, h, fill):
    return "".join(f'<rect x="{x}" y="{y+i*gap}" width="{w}" height="{h}" rx="{h/2}" fill="{fill}"/>' for i, w in enumerate(ws))


def main():
    # A: the lower half of the drop is a card
    A = ("M512 196C538 300 742 388 742 556V716A92 92 0 0 1 650 808H374A92 92 0 0 1 282 716V556C282 388 486 300 512 196Z")
    svg("a-vessel.svg", "Drop whose belly is a card", DARK, f'<path d="{A}" fill="url(#red)"/>' + lines(372, 542, [280, 280, 160], 84, 34, "#FFF1E8"))
    # B: a drop cut out of a card
    svg("b-cut.svg", "Card with a drop cut out", RED, f'<path fill-rule="evenodd" d="{squircle(252,252,520,96)}{drop(512,336,566,122)}" fill="url(#paper)"/>')
    # C: the card's lower edge runs down into a drop
    C = ("M330 232H694A78 78 0 0 1 772 310V560A78 78 0 0 1 694 638H664C612 638 596 668 596 716A84 84 0 0 1 428 716C428 668 412 638 360 638H330A78 78 0 0 1 252 560V310A78 78 0 0 1 330 232Z")
    svg("c-drip.svg", "Card running down into a drop", RED, f'<path d="{C}" fill="url(#paper)"/>' + lines(352, 350, [320, 200], 104, 40, "#C1142A"))
    # D: a card turned on its corner, one corner left sharp
    s = 440; R = 176
    D = f"M{-s/2+R} {-s/2}H{s/2}V{s/2-R}A{R} {R} 0 0 1 {s/2-R} {s/2}H{-s/2+R}A{R} {R} 0 0 1 {-s/2} {s/2-R}V{-s/2+R}A{R} {R} 0 0 1 {-s/2+R} {-s/2}Z"
    svg("d-turned.svg", "Card turned on its sharp corner", DARK, f'<path transform="translate(512 552) rotate(-45)" d="{D}" fill="url(#red)"/>' + lines(392, 530, [240, 150], 88, 38, "#FFF1E8"))
    # E: a drop falls out of the card and leaves its shape: card + drop share the lower corner
    E = f'<path d="{squircle(232,212,500,92)}" fill="url(#paper)"/>' + lines(322, 330, [300, 220], 100, 36, "#D9B8AC") + f'<path d="{drop(640,412,664,152)}" fill="url(#red)" stroke="#250C0F" stroke-width="40" paint-order="stroke"/>'
    svg("e-stamp.svg", "Drop over the corner of a card", DARK, E)

    # F: the turned card again, larger, in the three colourings
    def turned(s, r, tip=14):
        h = s / 2; k = .5523 * r; q = tip
        return (f"M{-h+r} {-h}H{h-q}A{q} {q} 0 0 1 {h} {-h+q}V{h-r}C{h} {h-r+k:.1f} {h-r+k:.1f} {h} {h-r} {h}"
                f"H{-h+r}C{-h+r-k:.1f} {h} {-h} {h-r+k:.1f} {-h} {h-r}V{-h+r}C{-h} {-h+r-k:.1f} {-h+r-k:.1f} {-h} {-h+r} {-h}Z")
    def f(name, title, tile, ink, line, r):
        svg(name, title, tile, f'<g transform="translate(512 552)"><path transform="rotate(-45)" d="{turned(452, r)}" fill="{ink}"/></g>'
            + lines(382, 506, [260, 260, 150], 76, 34, line))
    f("f1-paper.svg", "Turned card, red on paper", PAPER, "url(#red)", "#FFF6EF", 150)
    f("f2-red.svg", "Turned card, paper on red", RED, "url(#paper)", "#C1142A", 150)


if __name__ == "__main__":
    main()
