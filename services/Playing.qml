pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

// What is playing anywhere on the computer: the shell's own player, or any program, also a browser. The last one that
// started counts
Singleton {
    id: root

    // null stands for the shell's own player
    property var player: null
    readonly property bool own: player == null
    readonly property bool there: own ? Music.current != null && (Music.playing || Music.position > 0) : true
    readonly property bool playing: own ? Music.playing : player.isPlaying
    readonly property string title: own ? Music.current?.title ?? "" : player.trackTitle || player.identity
    readonly property string artist: own ? Music.current?.artist ?? "" : player.trackArtist ?? ""
    readonly property string cover: own ? (Music.current?.cover ? Music.fileUrl(Music.current.cover) : "") : player.trackArtUrl ?? ""
    readonly property real length: own ? Music.duration / 1000 : player.lengthSupported ? player.length : 0
    readonly property bool canSkip: own ? Music.queue.length > 1 : player.canGoNext

    function toggle() { own ? Music.toggle() : player.togglePlaying() }
    function next() { own ? Music.next() : player.next() }
    function previous() { own ? Music.previous() : player.previous() }
    function position() { return own ? Music.position / 1000 : player.position }
    function seek(seconds) { own ? Music.seek(seconds * 1000) : player.canSeek ? player.position = seconds : undefined }

    Variants {
        model: Mpris.players.values
        QtObject {
            required property MprisPlayer modelData
            readonly property bool on: modelData?.isPlaying ?? false
            onOnChanged: if (on) root.player = modelData
            Component.onCompleted: if (on) root.player = modelData
            // A closed program hands over to one that still plays, or to the shell's own player
            Component.onDestruction: if (root.player == modelData) root.player = Mpris.players.values.find(other => other != modelData && other.isPlaying) ?? null
        }
    }

    Connections {
        target: Music
        function onPlayingChanged() { if (Music.playing) root.player = null }
    }

    // The loudness of the last moments, 0 to 1, newest last. Only measured while something shows it
    property int watchers: 0
    readonly property var silence: Array(48).fill(0)
    property var levels: silence

    PwNodePeakMonitor {
        id: monitor
        node: Pipewire.defaultAudioSink
        enabled: root.watchers > 0 && root.playing
    }

    Timer {
        interval: 90
        repeat: true
        running: monitor.enabled
        property var heard: []
        // Between the quietest and the loudest of the last moments, because loud songs would fill every column otherwise
        onTriggered: {
            heard = heard.slice(-47).concat([monitor.peak])
            const low = Math.min(...heard), high = Math.max(...heard, low + 0.05)
            root.levels = root.levels.slice(1).concat([monitor.peak < 0.001 ? 0 : 0.15 + 0.85 * (monitor.peak - low) / (high - low)])
        }
        onRunningChanged: if (!running) { root.levels = root.silence; heard = [] }
    }
}
