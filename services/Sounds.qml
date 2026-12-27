pragma Singleton

import QtQuick
import Quickshell
import QtMultimedia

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
        return Settings.sounds && Settings.value(all[name].setting) && (!Settings.doNotDisturb || all[name].rank >= 2)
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
        if (player.playing && current != "" && all[current].rank > all[next].rank) return
        current = next
        player.stop()
        player.source = Qt.resolvedUrl("../sounds/" + next + ".wav")
        player.play()
    }

    function stop() {
        player.stop()
    }

    MediaDevices { id: devices }

    // The files are already matched to each other. Half the volume is the most they may have
    MediaPlayer {
        id: player
        audioOutput: AudioOutput { device: devices.defaultAudioOutput; volume: 0.5 }
    }
}
