pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// How busy and how warm the processor is, read from the kernel every two seconds
Singleton {
    id: root

    property int usage: 0
    property int temp: 0
    readonly property bool hot: temp >= Settings.processorHot
    // The last minutes, oldest first
    property var history: []

    property real idle: 0
    property real total: 0

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const parts = text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number)
            const all = parts.reduce((sum, part) => sum + part, 0)
            const rest = parts[3] + parts[4]
            if (root.total > 0 && all > root.total) {
                root.usage = Math.round(100 * (1 - (rest - root.idle) / (all - root.total)))
                root.history = root.history.concat([root.usage]).slice(-60)
            }
            root.total = all
            root.idle = rest
        }
    }

    // The first temperature of the processor's own sensor: the whole chip on Intel (coretemp) and AMD (k10temp, zenpower)
    Process {
        running: true
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do case $(cat $h/name) in coretemp|k10temp|zenpower|cpu_thermal) echo $h/temp1_input; exit;; esac; done"]
        stdout: SplitParser { onRead: path => sensor.path = path }
    }
    FileView {
        id: sensor
        printErrors: false
        onLoaded: root.temp = Math.round(parseInt(text()) / 1000) || 0
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: { stat.reload(); if (sensor.path != "") sensor.reload() }
    }
}
