pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// Changes of the whole screen that go square by square: light and dark. The displays are covered with a picture of
// themselves, the change is made below it, and the picture leaves
Singleton {
    id: root

    // "" at rest, "cover" while the pictures are taken, "leave" while they go
    property string phase: ""
    property point from
    property string display: ""
    property var change: null
    property int covered: 0

    Component.onCompleted: Settings.around = { dark: change => squares(change) }

    function squares(what) {
        if (Settings.still || Quickshell.screens.length == 0) { what(); return }
        if (phase != "") finish()
        change = what
        covered = 0
        where.running = true
    }

    function ready() { if (phase == "cover" && ++covered >= Quickshell.screens.length) make() }
    function make() {
        if (phase != "cover") return
        patience.stop()
        change?.()
        change = null
        below.restart()
    }
    // Something came in between, so the change happens without the squares
    function finish() { const left = change; change = null; phase = ""; patience.stop(); below.stop(); left?.() }

    // A display that sleeps never gives a picture
    Timer { id: patience; interval: 400; onTriggered: root.make() }
    // Until everything is drawn in its new colors
    Timer { id: below; interval: 90; onTriggered: root.phase = "leave" }

    Process {
        id: where
        command: ["hyprctl", "cursorpos", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let at = null
                try { at = JSON.parse(text) } catch (error) {}
                const screen = at ? Quickshell.screens.find(screen => at.x >= screen.x && at.x < screen.x + screen.width && at.y >= screen.y && at.y < screen.y + screen.height) : null
                root.display = screen?.name ?? ""
                root.from = screen ? Qt.point(at.x - screen.x, at.y - screen.y) : Qt.point(0, 0)
                root.phase = "cover"
                patience.restart()
            }
        }
    }
}
