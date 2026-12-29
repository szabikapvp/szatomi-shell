pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// Facts about this computer that don't change while it runs
Singleton {
    id: root

    property var read: ({})
    readonly property var facts: [
        ["Computer", read.host],
        ["Display", Displays.current.filter(config => !config.disabled).map(config => `${config.width} × ${config.height}`).join(", ")],
        ["Processor", read.cpu],
        ["Graphics", read.gpu],
        ["Memory", Memory.totalGb > 0 ? Math.round(Memory.totalGb / 1.0737) + " GB" : ""],
        ["System", read.os],
        ["Kernel", read.kernel],
        ["Hyprland", read.hyprland],
        ["Quickshell", read.quickshell],
        ["Shell", read.shell]
    ].filter(fact => fact[1])

    Process {
        running: true
        command: ["sh", "-c", `
            echo "host=$(uname -n)"; echo "kernel=$(uname -r)"
            echo "os=$(. /etc/os-release; echo "$PRETTY_NAME")"
            echo "cpu=$(sed -n 's/^model name[^:]*: //p' /proc/cpuinfo | head -1 | sed 's/(R)//g; s/(TM)//g; s/ [0-9]*-Core Processor//; s/ CPU.*//')"
            echo "gpu=$(lspci 2>/dev/null | sed -n 's/.*\\(VGA compatible\\|3D\\) controller: //p' | head -1 | sed 's/.*\\[\\(.*\\)\\].*/\\1/')"
            echo "hyprland=$(hyprctl version -j | sed -n 's/.*"tag": "v\\{0,1\\}\\([^"-]*\\).*/\\1/p')"
            echo "quickshell=$(qs --version | sed -n 's/^[^0-9]*\\([0-9.]*\\).*/\\1/p')"
            echo "shell=$({ [ -e "$1/.git" ] && git -C "$1" describe --tags --abbrev=0 --match "v[0-9]*" 2>/dev/null; } | sed s/^v// | grep . || cat "$1/VERSION" 2>/dev/null)"`, "sh", Quickshell.shellDir]
        stdout: StdioCollector { onStreamFinished: { const read = {}; for (const line of text.trim().split("\n")) read[line.slice(0, line.indexOf("="))] = line.slice(line.indexOf("=") + 1).trim(); root.read = read } }
    }
}
