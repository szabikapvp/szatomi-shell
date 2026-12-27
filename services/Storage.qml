pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Where the space went: the disks, the largest folders of the home folder, and the trash. Only looked at when asked
Singleton {
    id: root

    property var disks: []
    property var folders: []
    property real trash: 0
    readonly property bool measuring: sizes.running

    function refresh() { places.running = true; bin.running = true; if (!sizes.running) sizes.running = true }
    function said(bytes) { return bytes >= 1e12 ? (bytes / 1e12).toFixed(1) + " TB" : bytes >= 1e9 ? (bytes / 1e9).toFixed(1) + " GB" : Math.round(bytes / 1e6) + " MB" }
    function emptyTrash() { if (!Power.test) emptier.running = true }

    Process {
        id: places
        command: ["df", "-B1", "--output=source,used,avail,target", "-x", "tmpfs", "-x", "devtmpfs", "-x", "efivarfs", "-x", "overlay", "-x", "squashfs"]
        stdout: StdioCollector {
            onStreamFinished: {
                const seen = [], list = []
                for (const line of text.trim().split("\n").slice(1)) {
                    const [source, used, free, ...target] = line.trim().split(/\s+/)
                    // The parts of one disk that share their space are one, and the boot partition is nobody's concern
                    if (seen.includes(source) || /^\/(boot|efi)/.test(target.join(" "))) continue
                    seen.push(source)
                    list.push({ name: target.join(" ") == "/" ? "This computer" : target.join(" ").split("/").pop(), path: target.join(" "), used: Number(used), total: Number(used) + Number(free) })
                }
                root.disks = list
            }
        }
    }
    Process {
        id: sizes
        command: ["sh", "-c", "cd \"$HOME\" && du -xb --max-depth=1 . 2>/dev/null | grep -v '\t\.$' | sort -rn | head -n 10"]
        stdout: StdioCollector { onStreamFinished: root.folders = text.trim().split("\n").filter(line => line).map(line => { const [size, path] = line.split("\t"); return { name: path.replace(/^\.\//, ""), path: Quickshell.env("HOME") + path.slice(1), size: Number(size) } }) }
    }
    Process {
        id: bin
        command: ["sh", "-c", "du -sb \"${XDG_DATA_HOME:-$HOME/.local/share}/Trash/files\" 2>/dev/null | cut -f1"]
        stdout: StdioCollector { onStreamFinished: { const size = Number(text.trim()) || 0; root.trash = size > 8192 ? size : 0 } }
    }
    Process { id: emptier; command: ["gio", "trash", "--empty"]; onExited: root.refresh() }
}
