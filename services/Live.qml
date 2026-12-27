pragma Singleton

import QtQuick
import Quickshell

// What is running right now and shown on the bar: a recording and a shared screen with a red square, a timer, the
// stopwatch and the autoclicker with their icon. `text` is a function, so only the words change each second and not the list
Singleton {
    id: root

    readonly property bool recording: Recorder.running
    readonly property bool timer: Timers.running || Timers.ringing
    readonly property bool stopwatch: Timers.counting

    readonly property var entries: [
        recording && { name: "Recording, click to stop", glyph: "", text: () => Timers.text(Recorder.passed), open: () => Recorder.stop(), stop: () => Recorder.stop() },
        Sharing.active && { name: "Somebody sees your screen", glyph: "", text: () => "Shared", open: () => {}, stop: () => {} },
        timer && { name: "Timer", glyph: "hourglass", text: () => Timers.ringing ? "0:00" : Timers.text(Timers.left), open: () => Shortcuts.triggered("timer"), stop: () => { Timers.stopRinging(); Timers.cancel() } },
        AutoClicker.running && { name: "Autoclicker, click to stop", glyph: "cursor-click", text: () => "Clicking", open: () => AutoClicker.stop(), stop: () => AutoClicker.stop() },
        stopwatch && { name: "Stopwatch", glyph: "timer", text: () => Timers.text(Timers.passed), open: () => Shortcuts.triggered("timer"), stop: () => Timers.toggleStopwatch() }
    ].filter(entry => entry)
}
