import QtQuick
import Quickshell
import qs.components
import qs.config

// The growing panel, opened and closed by itself, for looking at its frames
ShellRoot {
    PanelWindow {
        screen: Quickshell.screens.find(screen => screen.name == "TEST") ?? Quickshell.screens[0]
        implicitWidth: 500; implicitHeight: 400; color: "transparent"
        Grow {
            id: panel
            x: 90; y: 30; width: 320; height: 300
            from: Qt.rect(230, 360, 30, 30); ring: Settings.ring
            StyledText { x: 16; y: 16; kind: "num"; text: "84%" }
        }
        Timer { interval: 1500; running: true; repeat: true; onTriggered: { panel.open = !panel.open; console.log("open", panel.open, Date.now()) } }
        FrameAnimation { running: panel.progress > 0 && panel.progress != 1; onTriggered: console.log("p", panel.progress.toFixed(3), panel.box.height.toFixed(0)) }
    }
}
