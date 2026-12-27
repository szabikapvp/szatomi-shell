pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// How busy the graphics card is. AMD says it directly, Intel only says how long it was idle, Nvidia has its own program
Singleton {
    id: root

    property bool supported: false
    property int usage: 0
    property int temp: 0
    property var history: []

    property string kind: ""
    property real lastIdle: -1
    property real lastTime: 0

    Process {
        running: true
        command: ["sh", "-c", `
            for d in /sys/class/drm/card*/device; do
                [ -r "$d/gpu_busy_percent" ] && echo "amd $d/gpu_busy_percent $(ls $d/hwmon/hwmon*/temp1_input 2>/dev/null | head -1)" && exit
            done
            for f in /sys/class/drm/card*/gt/gt0/rc6_residency_ms /sys/class/drm/card*/device/tile0/gt0/gtidle/idle_residency_ms; do
                [ -r "$f" ] && echo "intel $f" && exit
            done
            command -v nvidia-smi > /dev/null && echo "nvidia"
        `]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.trim().split(" ")
                root.kind = parts[0]
                if (parts[1]) busy.path = parts[1]
                if (parts[2]) heat.path = parts[2]
                if (root.kind == "nvidia") nvidia.running = true
            }
        }
    }

    FileView {
        id: busy
        printErrors: false
        onLoaded: {
            const value = parseFloat(text())
            if (root.kind == "amd") return root.record(value)
            const now = Date.now()
            if (root.lastIdle >= 0 && now > root.lastTime) root.record(100 * (1 - (value - root.lastIdle) / (now - root.lastTime)))
            root.lastIdle = value
            root.lastTime = now
        }
    }
    FileView { id: heat; printErrors: false; onLoaded: root.temp = Math.round(parseInt(text()) / 1000) || 0 }

    // Says a line every two seconds by itself
    Process {
        id: nvidia
        command: ["nvidia-smi", "--query-gpu=utilization.gpu,temperature.gpu", "--format=csv,noheader,nounits", "-l", "2"]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.split(",").map(Number)
                root.temp = parts[1] || 0
                root.record(parts[0])
            }
        }
    }

    Timer {
        interval: 2000
        running: busy.path != ""
        repeat: true
        onTriggered: { busy.reload(); if (heat.path != "") heat.reload() }
    }

    function record(value) {
        if (isNaN(value)) return
        supported = true
        usage = Math.round(Math.max(0, Math.min(100, value)))
        history = history.concat([usage]).slice(-60)
    }
}
