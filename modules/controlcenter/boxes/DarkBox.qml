import QtQuick

import qs.config

SwitchBox {
    glyph: "dark-theme"
    name: "Dark mode"
    detail: w > 1 ? (on ? "On" : "Off") : ""
    on: Settings.dark
    onSwitched: Settings.set("dark", !on)
}
