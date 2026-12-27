pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// Your servers, asked once a minute. Each is { name, addresses, port }, only ever in the local settings. A server is up
// if any of its addresses answers, so one that is reachable at home and from outside works in both places
Singleton {
    id: root

    readonly property var list: Settings.servers
    property var up: ({})
    property bool asked: false
    readonly property int upCount: list.filter(server => up[server.name]).length
    readonly property var down: asked ? list.filter(server => !up[server.name]) : []

    function check() { if (list.length > 0 && !asker.running) asker.running = true }
    onListChanged: Qt.callLater(check)

    // A ping, or a door that opens when there's a port. Addresses are arguments, never part of the script
    Process {
        id: asker
        command: ["sh", "-c", `
            for entry in "$@"; do
                name=\${entry%%|*}; rest=\${entry#*|}; port=\${rest%%|*}; addresses=\${rest#*|}
                answer=down
                for address in $addresses; do
                    case $address in -*) continue;; esac
                    if [ -n "$port" ]; then timeout 3 bash -c 'exec 3<>"/dev/tcp/$1/$2"' sh "$address" "$port" 2>/dev/null
                    else ping -c 1 -W 2 "$address" > /dev/null 2>&1; fi && answer=up && break
                done
                echo "$answer $name"
            done`, "sh"].concat(root.list.map(server => `${server.name}|${server.port ?? ""}|${server.addresses.join(" ")}`))
        stdout: StdioCollector {
            onStreamFinished: {
                const next = {}
                for (const line of text.trim().split("\n")) next[line.slice(line.indexOf(" ") + 1)] = line.startsWith("up ")
                root.up = next
                root.asked = true
            }
        }
    }

    Timer { interval: 60000; running: root.list.length > 0; repeat: true; triggeredOnStart: true; onTriggered: root.check() }
}
