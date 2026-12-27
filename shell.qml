//@ pragma IconTheme Adwaita
//@ pragma UseQApplication

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.config
import qs.services
import "modules/bar"
import "modules/barmenu"
import "modules/controlcenter"

ShellRoot {
    id: shell

    // Services nobody else asks for, which have to run from the start
    readonly property var started: [Look.rules, Notifications.unseen, Popups.shown, Shortcuts.wanted]

    readonly property var barScreens: Quickshell.screens.filter(screen => Settings.barEverywhere || screen.name == Displays.mainScreen?.name)

    LazyLoader { active: Power.test; source: "tests/ipc.qml" }

    // The bar of each display, by its name
    property var bars: ({})

    Variants {
        model: Quickshell.screens
        ControlCenter { bar: shell.barScreens.includes(modelData) ? shell.bars[modelData.name] ?? null : null }
    }

    Variants {
        model: shell.barScreens
        Scope {
            id: place
            required property var modelData
            Bar { id: bar; modelData: place.modelData }
            BarMenu { bar: bar }
            Component.onCompleted: shell.bars = Object.assign({}, shell.bars, { [modelData.name]: bar })
        }
    }

    Variants {
        model: Quickshell.screens
        PopupPiece { barred: shell.barScreens.includes(modelData) }
    }

    Connections {
        target: Shortcuts
        function onTriggered(action) {
            const display = Hyprland.focusedMonitor?.name ?? Displays.mainScreen?.name ?? ""
            if (action == "controlcenter") Panels.toggle("control", display)
            else if (action == "notification" && Notifications.line) Notifications.focused = true
        }
    }
}
