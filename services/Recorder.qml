pragma Singleton

import QtCore
import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// Records the screen with the sound of the computer, never the microphone and never the shell's own sounds. Only its own
// recorder is ever stopped. It runs beside the shell, so a shell that starts again finds it, see scripts/record.sh
Singleton {
    id: root

    property bool running: false
    property bool stopping: false
    // In milliseconds, like the times of the timers
    property real passed: 0
    property real since: 0
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("../scripts/record.sh").toString().replace(/^file:\/\//, ""))

    // In the folder this computer has for videos, whatever its language calls it
    readonly property string folder: decodeURIComponent(StandardPaths.writableLocation(StandardPaths.MoviesLocation).toString().replace(/^file:\/\//, "")) + "/Recordings"

    // Without an area it's the whole display
    function start(display, area) {
        if (running) return
        const file = `${folder}/Recording ${Qt.formatDateTime(new Date(), "yyyy-MM-dd hh.mm.ss")}.mp4`
        // Sizes have to be even for the video
        const even = size => Math.max(2, Math.floor(size / 2) * 2)
        const what = area ? ["-w", "region", "-region", `${even(area.width)}x${even(area.height)}+${Math.round(area.x)}+${Math.round(area.y)}`] : ["-w", display]
        begin(file, what.concat(["-f", "60", "-a", "app-inverse:" + Sounds.stream]))
    }
    function begin(file, what) {
        running = true
        stopping = false
        since = Date.now()
        passed = 0
        Quickshell.execDetached([script, "run", Settings.runtime, file].concat(what))
        watcher.wait = 30
        watcher.running = true
        Sounds.play("recording-starts")
    }

    // It finishes the file and then ends
    function stop() {
        if (!running || stopping) return
        stopping = true
        Quickshell.execDetached([script, "stop", Settings.runtime])
    }

    Timer { interval: 1000; repeat: true; running: root.running; onTriggered: root.passed = Date.now() - root.since }

    // Also at the start: one may still be running, or have ended while there was no shell
    Process {
        id: watcher
        property int wait: 1
        running: true
        command: [root.script, "watch", Settings.runtime, String(wait)]
        stdout: SplitParser { onRead: line => {
            const parts = line.slice(line.indexOf(" ") + 1).split("\t")
            if (line.startsWith("on ")) { root.since = Number(parts[0]) * 1000; root.running = true }
            else root.finished(parts[0] == "good", parts[1], parts[2] ?? "")
        } }
        onExited: { root.running = false; root.stopping = false }
    }

    function finished(good, file, problem) {
        if (good) Sounds.play("recording-stops")
        Notifications.send(good
            ? { app: "Recording", glyph: "record", title: "Recording", body: "It's in Recordings.", insists: true, button: { text: "Show", run: () => Quickshell.execDetached(["xdg-open", file.slice(0, file.lastIndexOf("/"))]) } }
            : { app: "Recording", glyph: "record", title: "Recording", body: "It stopped by itself." + (problem != "" ? " " + problem : ""), insists: true })
    }
}
