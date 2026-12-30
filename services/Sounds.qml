pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// The shell's sounds. When several things happen at once only the most important is heard: a low battery, a timer,
// something urgent, then the rest. Do not disturb leaves only the first two
Singleton {
    id: root

    // Each with its setting and how important it is
    readonly property var all: ({
        "low-battery": { setting: "soundLowBattery", rank: 3 },
        "timer": { setting: "soundTimer", rank: 2 },
        "urgent": { setting: "soundUrgent", rank: 1 },
        "notification": { setting: "soundNotification", rank: 0 },
        "screenshot": { setting: "soundScreenshot", rank: 0 },
        "charger": { setting: "soundCharger", rank: 0 },
        "connecting": { setting: "soundDevices", rank: 0 },
        "disconnecting": { setting: "soundDevices", rank: 0 },
        "recording-starts": { setting: "soundRecording", rank: 0 },
        "recording-stops": { setting: "soundRecording", rank: 0 },
        "locking": { setting: "soundLock", rank: 0 },
        "unlocking": { setting: "soundLock", rank: 0 },
        "startup": { setting: "soundStartup", rank: 0 }
    })

    property string waiting: ""
    property string current: ""

    function allowed(name) {
        return !muted && Settings.sounds && Settings.value(all[name].setting) && (!Settings.doNotDisturb || all[name].rank >= 2)
    }

    function play(name) {
        if (!allowed(name)) return
        if (waiting == "" || all[name].rank > all[waiting].rank) waiting = name
        Qt.callLater(start)
    }

    function start() {
        if (waiting == "") return
        const next = waiting
        waiting = ""
        if (player.running && current != "" && all[current].rank > all[next].rank) return
        current = next
        player.running = false
        player.file = decodeURIComponent(Qt.resolvedUrl("../sounds/" + next + ".wav").toString().replace(/^file:\/\//, ""))
        player.running = true
    }

    function stop() {
        player.running = false
    }

    // Under a name of their own, so a recording can leave them out and still have the music, which the shell plays itself
    readonly property string stream: "szatomi sounds"

    // Kept with the apps' volumes. A sound is too short to be changed while it plays, so it starts with the right one
    readonly property var app: ({ key: stream, streams: [] })
    readonly property real volume: Audio.appVolume(app)
    readonly property bool muted: Audio.appMuted(app)
    function setVolume(volume) { Audio.setAppVolume(app, volume) }
    function setMuted(muted) { Audio.setAppMuted(app, muted) }

    // The files are already matched to each other, and 0.354 is the most they may have. PipeWire's percentages are cubed.
    // WirePlumber would put back the volume of the last sound over this one
    Process {
        id: player
        property string file: ""
        command: ["pw-play", "--volume", (0.354 * Math.pow(root.volume, 3)).toFixed(4), "--latency", "20ms", "-P", JSON.stringify({ "application.name": root.stream, "node.name": root.stream, "media.name": root.stream, "state.restore-props": "false" }), file]
    }
}
