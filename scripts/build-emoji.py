#!/usr/bin/env python3
"""Writes assets/emoji.json, the list of the emoji and symbol picker. Only needed when Unicode has new ones.
The emoji are GTK's list, which comes from emojibase (MIT, https://github.com/milesj/emojibase). The symbols are
Unicode's own names. Needs python-gobject and gtk4"""
import json, os, unicodedata
import gi
gi.require_version("Gtk", "4.0")
from gi.repository import Gio, GLib, Gtk

resources = "/org/gtk/libgtk/emoji/"
names = Gio.resources_enumerate_children(resources, 0)
data = Gio.resources_lookup_data(resources + ("en.data" if "en.data" in names else names[0]), 0)
emoji = []
for form in ("a(aussasasu)", "a(ausasu)", "a(auss)"):
    try:
        rows = GLib.Variant.new_from_bytes(GLib.VariantType(form), data, True).unpack()
        if rows and rows[0][0] and 0 < rows[0][0][0] < 0x110000: break
    except Exception: continue
for row in rows:
    # The place of the skin color is a zero or the lightest one. The yellow ones are kept. Old signs need to be told
    # that they are emoji once the color is gone
    char = ""
    for code in row[0]:
        if code in (0, 0x1F3FB):
            if char and ord(char[-1]) < 0x1F000: char += "\ufe0f"
        else: char += chr(code)
    words = [word for part in row[2:] if isinstance(part, list) for word in part]
    group = row[-1] if isinstance(row[-1], int) else 0
    if group == 2 and len(char) == 1 and 0x1F3FB <= ord(char) <= 0x1F3FF: continue
    if group == 2 : continue
    emoji.append([char, row[1], " ".join(dict.fromkeys(words))])

def named(*parts):
    for part in parts:
        for code in (range(*part) if isinstance(part, tuple) else [ord(char) for char in part]):
            name = unicodedata.name(chr(code), "").lower()
            if name: yield [chr(code), name, ""]
symbols = list(named("–—‘’“”„‚«»‹›…·•†‡§¶©®™°′″‰№¿¡ªº", (0x20A0, 0x20C1), "¢£¥¤", "±×÷≈≠≤≥∞√∑∏∫∂∆∇∈∉∋∅∩∪⊂⊃⊆⊇∧∨¬∀∃∴∵∝∠⊥∥⌀", "¼½¾⅓⅔⅛⅜⅝⅞¹²³⁴⁵⁶⁷⁸⁹⁰ⁿ₀₁₂₃₄₅₆₇₈₉",
    (0x2190, 0x2200), (0x0391, 0x03A2), (0x03A3, 0x03AA), (0x03B1, 0x03CA), "⌘⌥⇧⌃⎋⌫⌦⏎⇥␣⏏", (0x2500, 0x2580), (0x2580, 0x25A0), (0x25A0, 0x2600), "★☆☀☁☂☃♠♡♢♣♤♥♦♧♩♪♫♬♭♮♯✓✔✕✖✗✘✚✦✧❖➔➜➤"))
place = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../assets/emoji.json")
json.dump({"emoji": emoji, "symbols": symbols}, open(place, "w"), ensure_ascii=False, separators=(",", ":"))
print(len(emoji), "emoji,", len(symbols), "symbols")
