import QtQuick
import Quickshell.Services.Pipewire

import qs.services

FillBox {
    readonly property var node: Pipewire.defaultAudioSource
    name: "Microphone"
    glyph: Audio.micMuted ? "mic-off" : "mic"
    value: Audio.micMuted ? 0 : Math.min(1, node?.audio?.volume ?? 0)
    page: "audio"
    onMoved: value => { if (!node?.audio) return; if (Audio.micMuted) Audio.toggleMicMute(); Audio.setVolume(node, value) }
    onSwitched: Audio.toggleMicMute()
}
