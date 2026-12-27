pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// How much memory is in use, read from the kernel every two seconds
Singleton {
    id: root

    property int usage: 0
    property real usedGb: 0
    property real totalGb: 0
    property var history: []

    FileView {
        id: info
        path: "/proc/meminfo"
        onLoaded: {
            const kb = name => parseInt(text().match(new RegExp("^" + name + ":\\s+(\\d+)", "m"))?.[1] ?? 0)
            const total = kb("MemTotal")
            if (total == 0) return
            const used = total - kb("MemAvailable")
            root.usage = Math.round(100 * used / total)
            root.usedGb = used * 1024 / 1e9
            root.totalGb = total * 1024 / 1e9
            root.history = root.history.concat([root.usage]).slice(-60)
        }
    }

    Timer { interval: 2000; running: true; repeat: true; onTriggered: info.reload() }
}
