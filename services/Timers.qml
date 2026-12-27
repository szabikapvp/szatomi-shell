pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// The timer and the stopwatch. They run on the clock, not by counting, so a sleeping computer or a restarted shell
// doesn't lose time
Singleton {
    id: root

    property alias ends: saved.ends
    property alias length: saved.length
    property alias paused: saved.paused
    property alias started: saved.started
    property alias stopped: saved.stopped
    property alias label: saved.label

    property real now: Date.now()
    readonly property bool running: ends > 0 || paused > 0
    readonly property real left: paused > 0 ? paused : Math.max(0, ends - now)
    readonly property bool counting: started > 0 || stopped > 0
    readonly property real passed: started > 0 ? now - started : stopped
    property bool ringing: false

    signal ended()

    FileView {
        id: file
        path: Quickshell.statePath("timer.json")
        blockLoading: true
        printErrors: false
        onAdapterUpdated: Qt.callLater(file.writeAdapter)
        adapter: JsonAdapter {
            id: saved
            // When it ends, how long it was, and what was left when it was paused, in ms
            property real ends: 0
            property real length: 0
            property real paused: 0
            property string label: ""
            // When the stopwatch started, or how far it was when it stopped
            property real started: 0
            property real stopped: 0
        }
    }
    Component.onCompleted: file.text()

    Timer {
        interval: 200
        repeat: true
        running: root.ends > 0 || root.started > 0
        triggeredOnStart: true
        onTriggered: {
            root.now = Date.now()
            if (root.ends > 0 && root.now >= root.ends) root.finish()
        }
    }

    function start(minutes, name) {
        length = minutes * 60000
        label = name ?? ""
        paused = 0
        now = Date.now()
        ends = now + length
    }

    function pause() {
        if (paused > 0) {
            now = Date.now()
            ends = now + paused
            paused = 0
        } else {
            paused = Math.max(1, ends - Date.now())
            ends = 0
        }
    }

    function cancel() { ends = 0; paused = 0; label = "" }

    function finish() {
        const late = now - ends
        cancelKeepingLabel()
        ended()
        // One that ended while the computer slept is only shown
        if (late < 60000) ring()
    }

    function cancelKeepingLabel() { ends = 0; paused = 0 }

    // Four strikes, a pause, again, until it's stopped or 30 seconds pass
    function ring() {
        ringing = true
        Sounds.play("timer")
        silence.restart()
    }

    function stopRinging() { ringing = false; Sounds.stop() }

    Timer { interval: 1610; repeat: true; running: root.ringing; onTriggered: Sounds.play("timer") }
    Timer { id: silence; interval: 30000; onTriggered: root.stopRinging() }

    function toggleStopwatch() {
        now = Date.now()
        if (started > 0) { stopped = now - started; started = 0 }
        else { started = now - stopped; stopped = 0 }
    }

    function clearStopwatch() { started = 0; stopped = 0 }

    // 18:40, and 1:18:40 from an hour up
    function text(ms) {
        const all = Math.max(0, Math.ceil(ms / 1000))
        const two = value => String(value).padStart(2, "0")
        const hours = Math.floor(all / 3600)
        return (hours > 0 ? hours + ":" + two(Math.floor(all % 3600 / 60)) : Math.floor(all / 60)) + ":" + two(all % 60)
    }
}
