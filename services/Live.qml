pragma Singleton

import QtQuick
import Quickshell

// What is running right now and shown with a red square on the bar: a timer, the stopwatch, a recording, the
// autoclicker. `text` is a function, so only the words change each second and not the list
Singleton {
    id: root

    property bool recording: false
    readonly property bool timer: Timers.running || Timers.ringing
    readonly property bool stopwatch: Timers.counting

    readonly property var entries: [
        timer && { name: "Timer", text: () => Timers.ringing ? "0:00" : Timers.text(Timers.left), open: () => Shortcuts.triggered("timer"), stop: () => { Timers.stopRinging(); Timers.cancel() } },
        stopwatch && { name: "Stopwatch", text: () => Timers.text(Timers.passed), open: () => Shortcuts.triggered("timer"), stop: () => Timers.toggleStopwatch() }
    ].filter(entry => entry)
}
