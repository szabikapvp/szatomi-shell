pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// Records the screen with the sound of the computer, never the microphone. Only its own recorder is ever stopped
Singleton {
    id: root

    readonly property bool running: recorder.running
    property bool stopping: false
    property int passed: 0
    property string file: ""
    property string problem: ""

    // Without an area it's the whole display
    function start(display, area) {
        if (recorder.running) return
        file = `${Settings.home}/Videos/Recording ${Qt.formatDateTime(new Date(), "yyyy-MM-dd hh.mm.ss")}.mp4`
        // Sizes have to be even for the video
        const even = size => Math.max(2, Math.floor(size / 2) * 2)
        const what = area ? ["-w", "region", "-region", `${even(area.width)}x${even(area.height)}+${Math.round(area.x)}+${Math.round(area.y)}`] : ["-w", display]
        problem = ""
        stopping = false
        passed = 0
        recorder.command = ["gpu-screen-recorder"].concat(what, ["-f", "60", "-a", "default_output", "-o", file])
        recorder.running = true
    }

    // It finishes the file and then ends
    function stop() {
        if (!recorder.running || stopping) return
        stopping = true
        recorder.signal(2)
    }

    Timer { interval: 1000; repeat: true; running: recorder.running; onTriggered: root.passed += 1 }

    Process {
        id: recorder
        onStarted: Sounds.play("recording-starts")
        stderr: SplitParser { onRead: line => { if (/error/i.test(line)) root.problem = line } }
        onExited: code => {
            const good = root.stopping || code == 0
            root.stopping = false
            if (good) Sounds.play("recording-stops")
            const file = root.file
            Notifications.send(good
                ? { app: "Recording", glyph: "record", title: "Recording", body: "It's in Videos.", insists: true, button: { text: "Show", run: () => Quickshell.execDetached(["xdg-open", file.slice(0, file.lastIndexOf("/"))]) } }
                : { app: "Recording", glyph: "record", title: "Recording", body: "It stopped by itself." + (root.problem != "" ? " " + root.problem : ""), insists: true })
        }
    }
}
