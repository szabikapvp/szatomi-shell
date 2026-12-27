import QtQuick

import qs.services

// The icon starts and stops clicking, the rest opens the autoclicker
ButtonTile {
    icon: "autoclicker"
    text: "Autoclicker"
    subtext: {
        if (AutoClicker.running) return Number(AutoClicker.clicks).toLocaleString(Qt.locale(), "f", 0) + " clicks"
        if (AutoClicker.targetMissing) return AutoClicker.targetName + " isn't open"
        return "Off · " + AutoClicker.targetName
    }
    active: AutoClicker.running

    onClicked: AutoClicker.toggle()
}
