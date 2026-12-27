pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// The brightness of the screen: the backlight of a laptop, or a monitor that listens over its cable (DDC). Without
// either there is nothing to set and nothing is shown
Singleton {
    id: root

    property int level: 0
    property bool available: false
    // "backlight", or "ddc" which is slow, so it's only told the last value
    property string way: ""

    Process {
        running: true
        command: ["sh", "-c", `
            if [ -n "$(ls /sys/class/backlight 2>/dev/null)" ] && command -v brightnessctl > /dev/null; then echo backlight
            elif command -v ddcutil > /dev/null && value=$(timeout 10 ddcutil getvcp 10 --brief 2>/dev/null | awk '/^VCP 10 C/{print int($4 * 100 / $5); exit}') && [ -n "$value" ]; then echo "ddc $value"; fi`]
        stdout: SplitParser {
            onRead: line => {
                root.way = line.split(" ")[0]
                root.level = parseInt(line.split(" ")[1]) || root.level
                root.available = root.way != ""
                if (root.way == "backlight") reader.running = true
            }
        }
    }

    // The keys of a laptop change it without the shell, the kernel says when
    Process {
        id: watcher
        running: root.way == "backlight"
        command: ["udevadm", "monitor", "--udev", "--subsystem-match=backlight"]
        stdout: SplitParser { onRead: line => { if (line.includes("change")) reader.running = true } }
    }
    Process {
        id: reader
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: SplitParser { onRead: line => { const value = parseInt(line.split(",")[3]); if (!isNaN(value) && !setter.running && root.pending < 0) root.level = value } }
    }

    property int pending: -1

    function setLevel(value) {
        level = pending = Math.max(Settings.brightnessMin, Math.min(100, Math.round(value)))
        if (!setter.running) next()
    }
    function adjust(by) { setLevel(level + by) }

    // Drags are faster than the programs, so only the newest value waits for its turn
    function next() {
        if (pending < 0) return
        setter.exec(way == "ddc" ? ["ddcutil", "setvcp", "10", String(pending), "--noverify"] : ["brightnessctl", "-c", "backlight", "set", pending + "%"])
        pending = -1
    }
    Process { id: setter; onExited: root.next() }
}
