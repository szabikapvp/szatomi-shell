pragma Singleton

import QtQuick
import Quickshell

// What is running right now and shown with a red square on the bar: a timer, the stopwatch, a recording, the
// autoclicker. `text` is a function, so only the words change each second and not the list
Singleton {
    id: root

    readonly property bool recording: Recorder.running
    readonly property bool timer: Timers.running || Timers.ringing
    readonly property bool stopwatch: Timers.counting

    readonly property var entries: [
        recording && { name: "Recording, click to stop", text: () => Timers.text(Recorder.passed), open: () => Recorder.stop(), stop: () => Recorder.stop() },
        Sharing.active && { name: "Somebody sees your screen", text: () => "Shared", open: () => {}, stop: () => {} },
        timer && { name: "Timer", text: () => Timers.ringing ? "0:00" : Timers.text(Timers.left), open: () => Shortcuts.triggered("timer"), stop: () => { Timers.stopRinging(); Timers.cancel() } },
        AutoClicker.running && { name: "Autoclicker, click to stop", text: () => "Clicking", open: () => AutoClicker.stop(), stop: () => AutoClicker.stop() },
        stopwatch && { name: "Stopwatch", text: () => Timers.text(Timers.passed), open: () => Shortcuts.triggered("timer"), stop: () => Timers.toggleStopwatch() }
    ].filter(entry => entry)
}
