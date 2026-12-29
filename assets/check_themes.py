#!/usr/bin/env python3
"""Checks every theme for missing fields, malformed colours and contrast.

    python3 assets/check_themes.py            all of themes/*.json
    python3 assets/check_themes.py a.json     the files named
    python3 assets/check_themes.py -v         with every ratio

Exits 1 if a theme fails. No packages needed.
"""
import json, pathlib, re, sys

THEMES = pathlib.Path(__file__).resolve().parent.parent / "themes"
COLOURS = ["card", "text", "keyword", "caret", "result", "variable", "operator", "link",
           "dimmed", "accent", "selection", "checkbox", "paper", "scrollbar"]
FIELDS = ["name", "appearance", *COLOURS]

# (foreground, background, least ratio). 4.5 is WCAG 2 AA for text of this size, 3 is AA for
# marks and controls. Dimmed text (checked-off items, hints) is held to 3, below AA for text.
CONTRAST = [
    ("text", "card", 4.5), ("keyword", "card", 4.5), ("result", "card", 4.5),
    ("variable", "card", 4.5), ("operator", "card", 4.5), ("link", "card", 4.5),
    ("text", "selection", 4.5),
    ("dimmed", "card", 3), ("caret", "card", 3), ("accent", "card", 3), ("checkbox", "card", 3),
    ("selection", "card", 1.2), ("scrollbar", "card", 1.3), ("paper", "card", 1.05),
]


def luminance(colour):
    parts = [int(colour[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    r, g, b = [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in parts]
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def ratio(a, b):
    hi, lo = sorted((luminance(a), luminance(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)


def check(path):
    """Answers (theme, problems, ratios)."""
    def once(pairs):
        keys = [k for k, _ in pairs]
        twice = sorted({k for k in keys if keys.count(k) > 1})
        if twice:
            raise ValueError("field given twice: " + ", ".join(twice))
        return dict(pairs)

    try:
        theme = json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=once)
    except (OSError, ValueError) as error:
        return {}, [f"can't be read: {error}"], []
    if not isinstance(theme, dict):
        return {}, ["is not a JSON object"], []
    problems = [f"missing {f}" for f in FIELDS if f not in theme]
    problems += [f"unknown field {f}" for f in theme if f not in FIELDS]
    if "name" in theme and not (isinstance(theme["name"], str) and theme["name"].strip()):
        problems.append("name is empty or not text")
    if "appearance" in theme and theme["appearance"] not in ("dark", "light"):
        problems.append("appearance must be dark or light")
    bad = {f for f in COLOURS if f in theme and not
           (isinstance(theme[f], str) and re.fullmatch(r"#[0-9A-Fa-f]{6}", theme[f]))}
    problems += [f"{f} is not #RRGGBB: {theme[f]!r}" for f in sorted(bad)]
    good = {f for f in COLOURS if f in theme} - bad
    ratios = []
    for front, back, least in CONTRAST:
        if front in good and back in good:
            value = ratio(theme[front], theme[back])
            ratios.append((front, back, value, least))
            if value < least:
                problems.append(f"{front} on {back} is {value:.2f}, needs {least}")
    if {"card", "text"} <= good and theme.get("appearance") in ("dark", "light"):
        dark = luminance(theme["card"]) < luminance(theme["text"])
        if dark != (theme["appearance"] == "dark"):
            problems.append(f"says {theme['appearance']}, but its card is not")
    return theme, problems, ratios


def main():
    verbose = "-v" in sys.argv[1:]
    paths = [pathlib.Path(a) for a in sys.argv[1:] if a != "-v"] or sorted(THEMES.glob("*.json"))
    if not paths:
        sys.exit("no themes found")
    failed, names = 0, {}
    for path in paths:
        theme, problems, ratios = check(path)
        name = theme.get("name")
        if isinstance(name, str):
            if name in names:
                problems.append(f"has the same name as {names[name]}")
            names[name] = path.name
        failed += bool(problems)
        shown = {f"{f}": v for f, b, v, _ in ratios if b == "card"}
        summary = " ".join(f"{k} {shown[k]:.1f}" for k in ("text", "keyword", "result", "dimmed") if k in shown)
        print(f"{'FAIL' if problems else 'ok  '} {path.name:<22} {summary}")
        for p in problems:
            print(f"       {p}")
        if verbose:
            for front, back, value, least in ratios:
                print(f"       {front:>9} on {back:<9} {value:5.2f}  (at least {least})")
    print(f"{len(paths) - failed} of {len(paths)} themes pass")
    sys.exit(bool(failed))


if __name__ == "__main__":
    main()
