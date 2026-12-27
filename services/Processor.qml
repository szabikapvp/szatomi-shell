pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

import qs.config

Singleton {

    property int usage: 0
    property int temp: 0
    readonly property bool hot: temp >= Settings.processorHot

    // Recent temperatures, oldest first, one per update
    property var tempHistory: []
    readonly property int historyLength: 60

    property var lastCpuIdle: 0
    property var lastCpuTotal: 0

    Process {
        id: usageProc
        command: ["sh", "-c", "head -1 /proc/stat"]
        stdout: SplitParser {
            onRead: data => {
                if (!data) return
                const parts = data.trim().split(/\s+/)
                const user = parseInt(parts[1]) || 0
                const nice = parseInt(parts[2]) || 0
                const system = parseInt(parts[3]) || 0
                const idle = parseInt(parts[4]) || 0
                const iowait = parseInt(parts[5]) || 0
                const irq = parseInt(parts[6]) || 0
                const softirq = parseInt(parts[7]) || 0

                const total = user + nice + system + idle + iowait + irq + softirq
                const idleTime = idle + iowait

                if (lastCpuTotal > 0) {
                    const totalDiff = total - lastCpuTotal
                    const idleDiff = idleTime - lastCpuIdle
                    if (totalDiff > 0) {
                        usage = Math.round(100 * (totalDiff - idleDiff) / totalDiff)
                    }
                }
                lastCpuTotal = total
                lastCpuIdle = idleTime
            }
        }
        Component.onCompleted: running = true
    }

    Process {
        id: tempProc
        // temp1 of the CPU's own sensor: the package on Intel (coretemp), Tctl on AMD (k10temp, zenpower)
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do case $(cat $h/name) in coretemp|k10temp|zenpower|cpu_thermal) cat $h/temp1_input; exit;; esac; done"]
        stdout: SplitParser {
            onRead: data => {
                // Millidegrees
                const value = Math.round(parseInt(data) / 1000)
                if (isNaN(value)) return
                temp = value
                tempHistory = tempHistory.concat([value]).slice(-historyLength)
            }
        }
        Component.onCompleted: running = true
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: {
            usageProc.running = true
            tempProc.running = true
        }
    }
}