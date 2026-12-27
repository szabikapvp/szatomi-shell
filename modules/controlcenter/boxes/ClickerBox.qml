import QtQuick

import qs.config
import qs.services

SwitchBox {
    glyph: w > 1 ? "cursor-click" : "cursor"
    name: "Autoclicker"
    detail: w > 1 ? (on ? "Clicking" : "Off") : ""
    on: AutoClicker.running
    live: on
    // Its window has what it clicks and how fast
    onSwitched: { if (on) AutoClicker.toggle(); else { Shortcuts.triggered("autoclicker"); done() } }
}
