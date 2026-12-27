import QtQuick

import qs.config

SwitchBox {
    glyph: "weather-moon"
    name: "Do not disturb"
    detail: w > 1 ? (on ? "On" : "Off") : ""
    on: Settings.doNotDisturb
    onSwitched: Settings.set("doNotDisturb", !on)
}
