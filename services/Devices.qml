pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Everything that is plugged in from outside: over USB, and displays. It's only for the sound, Bluetooth has its own in
// Popups. udev says when something happens, and then what is there is compared with what was there before
Singleton {
    id: root

    // A made-up place and program for tests
    property string sys: "/sys"
    property var watching: ["setpriv", "--pdeathsig", "TERM", "udevadm", "monitor", "--udev", "--subsystem-match=usb/usb_device", "--subsystem-match=drm"]

    // What was there last, or null before the first look
    property var known: null
    // Hubs and docks that just came, with the time. What is in them comes a little later and belongs to them
    property var fresh: ({})
    property string last: ""
    property real at: 0
    // While the computer sleeps or the displays are off, and until everything is back, things go and come by themselves
    property bool resting: false
    function rest() { back.stop(); resting = true }
    function wake() { if (resting) back.restart() }
    Timer { id: back; interval: 8000; onTriggered: { root.known = null; root.resting = false; root.look() } }

    function look() { settle.restart() }
    // One thing often says it several times, and some come back at once as something else
    Timer { id: settle; interval: 500; onTriggered: lister.running ? restart() : lister.running = true }

    function compare(now) {
        const before = known
        known = now
        if (before == null || resting) return
        const time = Date.now(), came = now.filter(one => !before.includes(one)), went = before.filter(one => !now.includes(one))
        // 1-3.2 is in 1-3
        const own = came.filter(one => !Object.keys(fresh).some(hub => time - fresh[hub] < 5000 && one.startsWith(hub + ".")))
        fresh = came.reduce((all, one) => Object.assign(all, { [one]: time }), Object.assign({}, fresh))
        const sound = own.length > 0 ? "connecting" : went.length > 0 && came.length == 0 ? "disconnecting" : ""
        // A fast hub is there twice, and the second half may come late
        if (sound == "" || sound == last && time - at < 1500) return
        last = sound
        at = time
        Sounds.play(sound)
    }

    // Each by where it's plugged in. Not what is built in: root hubs, what the computer says is fixed, a laptop's display
    Process {
        id: lister
        command: ["sh", "-c", `
            for device in "$1"/bus/usb/devices/*; do
                name=\${device##*/}
                case $name in *:*|usb*|'*') continue;; esac
                [ "$(cat "$device/removable" 2>/dev/null)" = fixed ] || echo "$name"
            done
            for status in "$1"/class/drm/*/status; do
                name=\${status%/status}; name=\${name##*/}
                case $name in *eDP*|*LVDS*|*DSI*|*Writeback*|'*') continue;; esac
                [ "$(cat "$status" 2>/dev/null)" = connected ] && echo "$name"
            done; true`, "sh", root.sys]
        stdout: StdioCollector { onStreamFinished: root.compare(text.split("\n").filter(line => line != "")) }
    }

    Process {
        id: monitor
        command: root.watching
        running: true
        stdout: SplitParser { onRead: line => { if (line.startsWith("UDEV ")) root.look() } }
        // When it ends by itself
        onRunningChanged: if (!running) again.restart()
    }
    Timer { id: again; interval: 5000; onTriggered: { root.known = null; monitor.running = true; root.look() } }

    // At the start things may still be coming
    Component.onCompleted: { resting = true; wake() }
}
