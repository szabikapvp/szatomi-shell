pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// How full the disk with the home folder is, and the programs that work the hardest while a page shows them
Singleton {
    id: root

    property real usedGb: 0
    property real totalGb: 0
    readonly property real freeGb: totalGb - usedGb
    readonly property int usage: totalGb > 0 ? Math.round(100 * usedGb / totalGb) : 0

    // { name, cpu, memory } of the programs, the hardest working first. Threads and copies of one count together
    property int watchers: 0
    property var programs: []

    Process {
        id: space
        running: true
        command: ["df", "-B1", "--output=used,avail", Quickshell.env("HOME")]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split("\n").pop().trim().split(/\s+/).map(Number)
                if (parts.length != 2) return
                root.usedGb = parts[0] / 1e9
                root.totalGb = (parts[0] + parts[1]) / 1e9
            }
        }
    }
    Timer { interval: 60000; running: true; repeat: true; onTriggered: space.running = true }

    Process {
        id: top
        command: ["sh", "-c", "top -b -n 2 -d 1 -w 200 -o %CPU | awk '/^top/{n++} n==2 && $1 ~ /^[0-9]+$/ {print $9, $6, $12}'; nproc"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                const cores = parseInt(lines.pop()) || 1
                const byName = {}
                for (const line of lines) {
                    const [cpu, resident, name] = line.trim().split(/\s+/)
                    if (!name) continue
                    const unit = { k: 1, m: 1024, g: 1048576, t: 1073741824 }[resident.slice(-1)]
                    const one = byName[name] ?? (byName[name] = { name: name, cpu: 0, memory: 0 })
                    one.cpu += parseFloat(cpu.replace(",", ".")) / cores
                    one.memory += parseFloat(resident.replace(",", ".")) * (unit ?? 1) / 1048576
                }
                root.programs = Object.values(byName).sort((a, b) => b.cpu - a.cpu || b.memory - a.memory)
            }
        }
    }
    Timer { interval: 3000; running: root.watchers > 0; repeat: true; triggeredOnStart: true; onTriggered: top.running = true }
}
