pragma Singleton

import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io

import qs.config

// The music player: the songs and playlists in the music folder, and what's playing. Playlists are the folders in its
// playlists folder, the one with an empty id holds every song. The queue is the playing playlist in play order,
// shuffled or not, so going forward and back always follows the same order
Singleton {
    id: root

    // The folder setting with ~ expanded
    readonly property string folder: Settings.musicFolder.replace(/^~(?=\/|$)/, Quickshell.env("HOME"))
    readonly property string scanScript: decodeURIComponent(Qt.resolvedUrl("music/scan.py").toString().replace(/^file:\/\//, ""))
    readonly property string cacheFolder: Quickshell.env("HOME") + "/.cache/quickshell/music"

    // Every song as { path, title, artist, album, year, track, duration, cover, playlist }, in folder order
    property var tracks: []
    // As { id, name, cover, count }, every song first
    property var playlists: []
    readonly property var byPath: tracks.reduce((map, track) => {
        map[track.path] = track
        return map
    }, {})
    // Read the folder at least once, so empty means there's nothing in it
    property bool scanned: false
    readonly property bool scanning: scanner.running

    // Paths of the playing playlist in play order, and where in it the player is
    property var queue: []
    property int index: -1
    readonly property string currentPath: queue[index] ?? ""
    readonly property var current: byPath[currentPath] ?? null
    readonly property string playlist: saved.playlist
    readonly property var currentPlaylist: playlists.find(entry => entry.id == saved.playlist) ?? null

    readonly property bool shuffle: saved.shuffle
    // "off", "playlist" or "song"
    readonly property string loop: saved.loop
    // The player's own volume, 0 to 1, set in the volume mixer
    readonly property real volume: saved.volume
    readonly property bool muted: saved.muted

    readonly property bool playing: player.playbackState == MediaPlayer.PlayingState
    readonly property real position: player.position
    // The player only knows it once the song loaded, the scan did before
    readonly property real duration: player.duration > 0 ? player.duration : current?.duration ?? 0
    readonly property bool seekable: player.seekable
    // Why the current song can't play, empty while it can
    property string error: ""

    onCurrentPathChanged: if (currentPath != "") saved.path = currentPath
    onFolderChanged: scan()

    // Remembers what played and how, across restarts
    FileView {
        id: stateFile

        path: Quickshell.statePath("music.json")
        blockLoading: true
        // Volume drags change it many times a second
        onAdapterUpdated: saveLater.restart()

        adapter: JsonAdapter {
            id: saved
            property string playlist: ""
            property string path: ""
            property bool shuffle: false
            property string loop: "off"
            property real volume: 1
            property bool muted: false
        }
    }

    Timer {
        id: saveLater
        interval: 1000
        onTriggered: stateFile.writeAdapter()
    }

    // Reading the text forces the saved state to load before the first scan picks up where it left off
    Component.onCompleted: {
        stateFile.text()
        scan()
    }

    MediaDevices {
        id: devices
    }

    MediaPlayer {
        id: player

        // Bound, so a new default output, like headphones connecting, takes the music along
        audioOutput: AudioOutput {
            device: devices.defaultAudioOutput
            // Qt's volume is linear. PipeWire's percentages are cubed, so music at 50% is as loud as an app at 50%
            volume: Math.pow(saved.volume, 3)
            muted: saved.muted
        }

        // Later, so the next song doesn't load from inside the signal of the one ending
        onMediaStatusChanged: if (mediaStatus == MediaPlayer.EndOfMedia) Qt.callLater(root.advance)
        onErrorOccurred: (error, errorString) => root.error = errorString
    }

    // LIBRARY

    // A folder change mid scan reads again once it's done
    property bool rescan: false

    Process {
        id: scanner

        stdout: StdioCollector {
            onStreamFinished: {
                let result
                try {
                    result = JSON.parse(text)
                } catch (error) {
                    return
                }
                root.tracks = result.tracks
                root.playlists = [{ id: "", name: "All songs", cover: "", count: result.tracks.length }].concat(result.playlists.map(entry => {
                    const songs = result.tracks.filter(track => track.playlist == entry.id)
                    return { id: entry.id, name: root.nameOf(entry.id), cover: entry.cover || (songs.find(track => track.cover)?.cover ?? ""), count: songs.length }
                }))
                root.scanned = true
                root.sync()
            }
        }

        onExited: if (root.rescan) root.scan()
    }

    // Cheap after the first time, only new or changed songs are read, so it runs whenever the player opens
    function scan() {
        if (scanner.running) {
            rescan = true
            return
        }
        rescan = false
        scanner.exec(["python3", scanScript, folder, cacheFolder, Settings.musicExtensions.join(",")])
    }

    // Folder names as titles, christmas_songs as Christmas songs
    function nameOf(id) {
        const name = id.replace(/_/g, " ")
        return name.charAt(0).toUpperCase() + name.slice(1)
    }

    function tracksOf(id) {
        return id == "" ? tracks : tracks.filter(track => track.playlist == id)
    }

    // Keeps the queue to the songs still there. The first scan picks up the song that played last, paused
    function sync() {
        const id = playlists.some(entry => entry.id == saved.playlist) ? saved.playlist : ""
        const paths = tracksOf(id).map(track => track.path)
        const present = new Set(paths)
        if (id == saved.playlist && queue.length == paths.length && queue.every(path => present.has(path))) return

        const keep = currentPath != "" ? currentPath : saved.path
        saved.playlist = id
        queue = order(id, present.has(keep) ? keep : "")

        // Still there, so it carries on undisturbed
        if (keep != "" && keep == currentPath && present.has(keep)) {
            index = queue.indexOf(keep)
            return
        }

        // Picked up from last time, paused. Or it's gone, which stops the player
        load(present.has(keep) ? queue.indexOf(keep) : -1, false)
    }

    // The playlist's songs in play order. Shuffled, first stays at the front so the song playing carries on
    function order(id, first) {
        const paths = tracksOf(id).map(track => track.path)
        if (!saved.shuffle) return paths

        const rest = paths.filter(path => path != first)
        for (let i = rest.length - 1; i > 0; i--) {
            const j = Math.floor(Math.random() * (i + 1))
            const swap = rest[i]
            rest[i] = rest[j]
            rest[j] = swap
        }
        return first != "" ? [first].concat(rest) : rest
    }

    // PLAYING

    // A song from a playlist, or the playlist from its start, which is a random song when shuffled
    function play(id, path = "") {
        saved.playlist = id
        queue = order(id, path)
        load(path != "" ? queue.indexOf(path) : 0, true)
    }

    // The whole playlist, shuffled or in order
    function playAll(id, shuffled) {
        saved.shuffle = shuffled
        play(id)
    }

    function load(at, autoplay) {
        index = at
        error = ""
        const source = currentPath != "" ? fileUrl(currentPath) : ""
        // The same song again starts over
        if (player.source.toString() == source) player.setPosition(0)
        else player.source = source
        if (autoplay && source != "") player.play()
        else if (source == "") player.stop()
    }

    // Starts on the playlist that played last when nothing is loaded
    function toggle() {
        if (!current) {
            if (tracks.length > 0) play(currentPlaylist ? saved.playlist : "")
            return
        }
        if (playing) player.pause()
        else player.play()
    }

    function next() {
        step(1, playing)
    }

    // Past the start of a song goes back to its start, at the first song of a playlist that doesn't loop too
    function previous() {
        if (player.position > Settings.musicRestartThreshold || index <= 0 && saved.loop == "off") player.setPosition(0)
        else step(-1, playing)
    }

    // A song ended on its own
    function advance() {
        if (saved.loop == "song") {
            player.setPosition(0)
            player.play()
        } else step(1, true)
    }

    // Off either end goes around. Only a looping playlist keeps playing there, a shuffled one in a new order
    function step(direction, keepPlaying) {
        if (queue.length == 0) return
        let at = index + direction
        if (at < 0 || at >= queue.length) {
            if (saved.loop == "off") keepPlaying = false
            if (saved.shuffle && at >= queue.length) queue = order(saved.playlist, "")
            at = (at + queue.length) % queue.length
        }
        load(at, keepPlaying)
    }

    function seek(position) {
        player.setPosition(position)
    }

    // The order changes around the song playing, so it carries on
    function setShuffle(on) {
        saved.shuffle = on
        if (!current) return
        const path = currentPath
        queue = order(saved.playlist, path)
        index = queue.indexOf(path)
    }

    function setVolume(volume) {
        saved.volume = Math.max(0, Math.min(1, volume))
    }

    function setMuted(muted) {
        saved.muted = muted
    }

    // Off, then the playlist, then the song, then off again
    function cycleLoop() {
        saved.loop = ({ off: "playlist", playlist: "song", song: "off" })[saved.loop] ?? "off"
    }

    // HELPERS

    function fileUrl(path) {
        return "file://" + path.split("/").map(encodeURIComponent).join("/")
    }

    // 3:07, or 1:02:45 for long ones
    function formatTime(ms) {
        const total = Math.max(0, Math.floor(ms / 1000))
        const hours = Math.floor(total / 3600)
        const minutes = Math.floor(total % 3600 / 60)
        const seconds = String(total % 60).padStart(2, "0")
        return hours > 0 ? hours + ":" + String(minutes).padStart(2, "0") + ":" + seconds : minutes + ":" + seconds
    }

    // Who made it and where it's from, as one line
    function credit(track) {
        return [track?.artist || "Unknown artist", track?.album].filter(part => part).join(" · ")
    }
}
