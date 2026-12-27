//@ pragma IconTheme Adwaita
//@ pragma UseQApplication

import QtQuick
import Quickshell

import qs.config
import qs.services
import "modules/bar"
import "modules/barmenu"

ShellRoot {
    id: shell

    // Services nobody else asks for, which have to run from the start
    readonly property var started: [Look.rules, Notifications.unseen, Popups.shown, Shortcuts.wanted]

    readonly property var barScreens: Quickshell.screens.filter(screen => Settings.barEverywhere || screen.name == Displays.mainScreen?.name)

    LazyLoader { active: Power.test; source: "tests/ipc.qml" }

    Variants {
        model: shell.barScreens
        Scope {
            id: place
            required property var modelData
            Bar { id: bar; modelData: place.modelData }
            BarMenu { bar: bar }
        }
    }

    Variants {
        model: Quickshell.screens
        PopupPiece { barred: shell.barScreens.includes(modelData) }
    }

    Connections {
        target: Shortcuts
        function onTriggered(action) {
            if (action == "notification" && Notifications.line) Notifications.focused = true
        }
    }
}
