pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// Starts the chosen programs once after every login, not when only the shell starts again
Singleton {
    id: root

    readonly property var list: Settings.autostart
    function add(id) { if (!list.includes(id)) Settings.set("autostart", Array.from(list).concat([id])) }
    function remove(id) { Settings.set("autostart", Array.from(list).filter(one => one != id)) }

    function run() { marker.running = true }

    // The desktop entries are read when they're first asked for, so this waits until they're here
    property bool due: false
    readonly property var entries: DesktopEntries.applications.values
    readonly property bool ready: due && entries.length > 0
    onReadyChanged: {
        if (!ready) return
        Qt.callLater(() => root.due = false)
        for (const id of list) {
            const entry = entries.find(one => one.id == id)
            if (entry) Apps.launch(entry)
        }
    }

    // The mark lives as long as this Hyprland does. mkdir fails when it's there already
    Process {
        id: marker
        command: ["sh", "-c", "mkdir \"$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/szatomi-started\" 2>/dev/null"]
        onExited: code => root.due = code == 0
    }
}
