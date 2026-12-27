pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire

import qs.config

// Quick pop-ups: one look, then gone. A second change updates the one that's there, on the display with the pointer
Singleton {
    id: root

    property bool shown: false
    property string glyph: ""
    property string words: ""
    // How full the block is, 0 to 1. Things without an amount are full or empty
    property real value: 0
    property string display: ""
    // Nothing interrupts while a reply is written, and the control center already shows these values
    property bool quiet: false

    function show(icon, text, amount) {
        if (quiet) return
        glyph = icon
        words = text
        value = amount
        display = Hyprland.focusedMonitor?.name ?? Quickshell.screens[0]?.name ?? ""
        shown = true
        leaving.restart()
    }

    function state(icon, text, on) { show(icon, text, on ? 1 : 0) }

    Timer {
        id: leaving
        interval: 1500
        onTriggered: root.shown = false
    }

    // The first values after starting aren't changes
    property bool settled: false
    Timer { interval: 2000; running: true; onTriggered: root.settled = true }

    readonly property string volumeText: Audio.isMuted ? "Muted" : Audio.level + "%"
    readonly property var sink: Pipewire.defaultAudioSink
    // Another output has another volume, which nobody changed
    onSinkChanged: { settled = false; resettle.restart() }
    Timer { id: resettle; interval: 1000; onTriggered: root.settled = true }

    onVolumeTextChanged: if (settled && !["volume", "control"].includes(Panels.open)) show(Audio.icon, volumeText, Audio.isMuted ? 0 : Audio.level / 100)

    Connections {
        target: Audio
        function onMicMutedChanged() { if (root.settled) root.state(Audio.micMuted ? "mic-off" : "mic", Audio.micMuted ? "Microphone off" : "Microphone on", !Audio.micMuted) }
    }

    Connections {
        target: Brightness
        function onLevelChanged() { if (root.settled && Panels.open != "control") root.show("weather-sunny", Brightness.level + "%", Brightness.level / 100) }
    }

    Connections {
        target: Battery
        enabled: Battery.available
        function onPluggedInChanged() {
            if (!root.settled) return
            root.show(Battery.pluggedIn ? "battery-charge" : "battery-5", Battery.level + "%", Battery.level / 100)
            if (Battery.pluggedIn) Sounds.play("charger")
        }
    }

    Connections {
        target: Keyboard
        function onCapsChanged() { if (root.settled) root.state("keyboard-shift-uppercase", Keyboard.caps ? "Caps lock on" : "Caps lock off", Keyboard.caps) }
        function onCodeChanged() { if (root.settled && Keyboard.layouts.length > 1) root.state("keyboard", Keyboard.name, true) }
    }

    Connections {
        target: Bluetooth
        property var last: null
        function onConnectedDeviceChanged() {
            const device = Bluetooth.connectedDevice ?? last
            if (device && root.settled) root.state(Bluetooth.deviceIcon(device), Bluetooth.connectedDevice ? device.name : "Disconnected", Bluetooth.connectedDevice != null)
            last = Bluetooth.connectedDevice
        }
    }
}
