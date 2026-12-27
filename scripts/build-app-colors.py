#!/usr/bin/env python3
"""Makes the color files of KDE's programs, like Dolphin, out of values/szatomi.json. refresh-design.sh runs it."""
import json, pathlib

top = pathlib.Path(__file__).resolve().parent.parent
values = json.loads((top / "values/szatomi.json").read_text())


def rgb(color):
    return ",".join(str(int(color[i:i + 2], 16)) for i in (1, 3, 5))


def group(name, c, ground, other, text="text", muted="muted", accent="text"):
    return f"[Colors:{name}]\n" + "".join(f"{key}={rgb(c[value])}\n" for key, value in {
        "BackgroundNormal": ground, "BackgroundAlternate": other,
        "ForegroundNormal": text, "ForegroundActive": text, "ForegroundInactive": muted,
        "ForegroundLink": accent, "ForegroundVisited": muted, "ForegroundNegative": "accent-text",
        "ForegroundNeutral": text, "ForegroundPositive": text,
        "DecorationFocus": "focus", "DecorationHover": "border-strong",
    }.items())


for mode, name in (("light", "SzatomiLight"), ("dark", "SzatomiDark")):
    c = values[mode]
    parts = [
        f"[General]\nColorScheme={name}\nName=Szatomi {mode}\nshadeSortColumn=false\n",
        "[KDE]\ncontrast=0\n",
        f"[WM]\nactiveBackground={rgb(c['bg'])}\nactiveForeground={rgb(c['text'])}\n"
        f"inactiveBackground={rgb(c['bg'])}\ninactiveForeground={rgb(c['muted'])}\n",
        group("Window", c, "bg", "surface-side"),
        group("View", c, "surface", "surface-hover"),
        group("Button", c, "control", "control-hover"),
        group("Header", c, "bg", "surface-side"),
        group("Tooltip", c, "float", "float-hover"),
        group("Complementary", c, "surface-side", "bg"),
        # Black on white, white on black
        group("Selection", c, "inverse", "inverse-hover", "on-inverse", "inverse-muted", "on-inverse"),
    ]
    (top / "apps" / f"{name}.colors").write_text("\n".join(parts))
