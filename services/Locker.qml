pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// Locks the screen. The lock screen is a process of its own (lock.qml), this one starts it, knows whether it's there,
// and tells it what only the running shell knows: what is playing, and the wallpaper of each display
Singleton {
    id: root

    readonly property string folder: Settings.runtime
    readonly property string shell: decodeURIComponent(Qt.resolvedUrl("..").toString().replace(/^file:\/\//, "").replace(/\/$/, ""))
    readonly property bool locked: state.text().trim() == "locked"
    // From asking until it is there
    property bool locking: false

    onLockedChanged: {
        locking = false
        Sounds.play(locked ? "locking" : "unlocking")
        if (locked) tell()
    }

    // Another lock screen can be used instead of this one. It isn't waited for before sleeping
    readonly property bool foreign: Settings.value("lockCommand") != ""

    function lock(idle) {
        if (foreign) { Quickshell.execDetached(["sh", "-c", 'pidof -q "${1%% *}" || exec $1', "sh", Settings.value("lockCommand")]); return }
        // Asked again it does nothing, the script knows for sure whether one is there. This file only says what it was last
        locking = true
        patience.restart()
        tell()
        Quickshell.execDetached({ command: [shell + "/scripts/lock.sh", folder], environment: { SZATOMI_LOCK: idle ? "idle" : "now" } })
    }
    Timer { id: patience; interval: 5000; onTriggered: root.locking = false }

    // Written by the script. It exists from the start, because a missing file can't be watched
    FileView {
        id: state
        path: root.folder + "/state"
        watchChanges: true
        blockLoading: true
        printErrors: false
        onFileChanged: reload()
    }
    Process {
        running: true
        command: ["sh", "-c", `mkdir -p "$1" && chmod 700 "$1" && flock -n "$1/only-one" sh -c "printf open > \"\$1/state\"" sh "$1"`, "sh", root.folder]
        onExited: state.reload()
    }

    // FOR THE LOCK SCREEN

    readonly property var screens: {
        const all = {}
        Quickshell.screens.forEach(screen => all[screen.name] = Wallpaper.forScreen(screen.name))
        return all
    }
    onScreensChanged: Qt.callLater(remember)
    // In the state folder, so the lock screen also has it when the shell is gone
    FileView { id: places; path: Quickshell.statePath("screens.json"); printErrors: false }
    function remember() { places.setText(JSON.stringify(screens)); share() }

    // The login screen gets a copy of how things look, and nothing else. login/on.sh takes it over
    readonly property var looks: {
        const values = {}
        for (const key of ["dark", "scale", "textScale", "corners", "accent", "timeFormat", "dateFormat", "animationSpeed", "lessMotion"]) if (Settings.isChanged(key)) values[key] = Settings.value(key)
        return values
    }
    onLooksChanged: Qt.callLater(share)
    FileView { id: look; path: Quickshell.statePath("login.json"); printErrors: false }
    FileView { id: lookScreens; path: Quickshell.statePath("login-screens.json"); printErrors: false }
    FileView { id: lookKeyboard; path: Quickshell.statePath("login-keyboard.lua"); printErrors: false }
    function share() {
        look.setText(JSON.stringify({ version: 1, values: looks }))
        const picture = Wallpaper.current
        lookScreens.setText(JSON.stringify({ all: Wallpaper.path(picture) ? picture.replace(Wallpaper.path(picture), "/var/lib/szatomi-login/wallpaper") : picture }))
        if (Wallpaper.path(picture)) Quickshell.execDetached(["ln", "-sfn", Wallpaper.path(picture), Quickshell.statePath("login-wallpaper")])
        if (Look.layout != "") lookKeyboard.setText(`hl.config({ input = {${Look.layout} } })\n`)
    }

    readonly property var song: Playing.there ? { title: Playing.title, artist: Playing.artist, cover: Playing.cover, playing: Playing.playing } : ({})
    onSongChanged: if (locked) Qt.callLater(tell)
    FileView { id: music; path: root.folder + "/playing.json"; printErrors: false }
    function tell() { music.setText(JSON.stringify(song)) }

    IpcHandler {
        target: "player"
        function toggle(): void { Playing.toggle() }
        function next(): void { Playing.next() }
        function previous(): void { Playing.previous() }
    }
}
