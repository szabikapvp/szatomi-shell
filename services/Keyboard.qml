pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Caps lock and the language of the keyboard. Read again whenever Hyprland says one of them changed
Singleton {
    id: root

    property bool caps: false
    property bool touchpad: false
    property var layouts: []
    property int index: 0
    // The language in words, and in two letters for the bar
    property string name: ""
    readonly property string code: (layouts[index] ?? "").toUpperCase()

    function next() { Quickshell.execDetached(["hyprctl", "switchxkblayout", "main", "next"]) }

    Component.onCompleted: reader.running = true

    Process {
        id: reader
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let board
                try {
                    const devices = JSON.parse(text)
                    root.touchpad = devices.mice.some(one => /touchpad|trackpad/i.test(one.name))
                    const boards = devices.keyboards
                    board = boards.find(one => one.main) ?? boards[0]
                } catch (error) { return }
                if (!board) return
                root.layouts = board.layout.split(",").map(layout => layout.trim())
                root.index = board.active_layout_index ?? 0
                root.name = board.active_keymap
                root.caps = board.capsLock
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name == "activelayout" || event.name == "custom" && event.data == "szatomi-caps") reader.running = true
        }
    }
}
