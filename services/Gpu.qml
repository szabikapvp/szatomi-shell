pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// How busy the graphics card is. AMD says it directly, on Intel every program says it for itself, Nvidia has its own program
Singleton {
    id: root

    property bool supported: false
    property int usage: 0
    property int temp: 0
    property var history: []

    property string kind: ""

    Process {
        running: true
        command: ["sh", "-c", `
            for d in /sys/class/drm/card*/device; do
                [ -r "$d/gpu_busy_percent" ] && echo "amd $d/gpu_busy_percent $(ls $d/hwmon/hwmon*/temp1_input 2>/dev/null | head -1)" && exit
            done
            for d in /sys/class/drm/card*/device/driver; do
                case $(readlink "$d") in */i915|*/xe) echo intel && exit;; esac
            done
            command -v nvidia-smi > /dev/null && echo "nvidia"
        `]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.trim().split(" ")
                root.kind = parts[0]
                if (parts[1]) busy.path = parts[1]
                if (parts[2]) heat.path = parts[2]
                if (root.kind == "intel") intel.running = true
                if (root.kind == "nvidia") nvidia.running = true
            }
        }
    }

    FileView {
        id: busy
        printErrors: false
        onLoaded: root.record(parseFloat(text()))
    }
    FileView { id: heat; printErrors: false; onLoaded: root.temp = Math.round(parseInt(text()) / 1000) || 0 }

    // Both say a line every two seconds by themselves
    Process {
        id: intel
        command: ["bash", decodeURIComponent(Qt.resolvedUrl("gpu-load.sh").toString().replace(/^file:\/\//, ""))]
        stdout: SplitParser { onRead: line => root.record(parseFloat(line)) }
    }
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
