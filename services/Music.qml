pragma Singleton

import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io

import qs.config

// The music player: the songs in the music folder, the playlists, and what's playing. A list of songs has an id: empty
// for every song, "favorites", "album:" or "artist:" with the name, or the id of a playlist. The queue is the playing list
// in play order, shuffled or not, so going forward and back always follows the same order. Files are never changed
Singleton {
    id: root

    readonly property string folder: Settings.musicFolder
    readonly property string scanScript: decodeURIComponent(Qt.resolvedUrl("music/scan.py").toString().replace(/^file:\/\//, ""))
    readonly property string cacheFolder: Quickshell.cachePath("music")

    // Every song as { path, title, artist, album, year, track, duration, cover, playlist }, in folder order
    property var tracks: []
    // As { id, name, songs }, where songs are paths inside the music folder
    readonly property var playlists: lists.playlists
    readonly property var favorites: lists.favorites
    readonly property var likes: new Set(Array.from(lists.favorites))
    readonly property var albums: groups(track => track.album, "album:")
    readonly property var artists: groups(track => track.artist, "artist:")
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

    readonly property bool shuffle: saved.shuffle
    // "off", "playlist" or "song"
    readonly property string loop: saved.loop
    // The player's own volume, 0 to 1, set in the mixer on the Audio page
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

    // The playlists and the favorites
    FileView {
        id: listsFile
        path: Quickshell.statePath("playlists.json")
        blockLoading: true
        printErrors: false
        onAdapterUpdated: Qt.callLater(listsFile.writeAdapter)
        adapter: JsonAdapter {
            id: lists
            property var playlists: []
            property var favorites: []
            // Folders in the playlists folder that were made into a playlist once
            property var folders: []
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
        listsFile.text()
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
                root.takeOver(result.playlists.map(entry => entry.id))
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

    // Folders were the playlists once. Each is read in one time, after that the playlist is its own
    function takeOver(names) {
        const fresh = names.filter(name => !Array.from(lists.folders).includes(name))
        if (fresh.length == 0) return
        lists.playlists = Array.from(lists.playlists).concat(fresh.map((name, i) => ({ id: "list:" + Date.now().toString(36) + i, name: nameOf(name), songs: tracks.filter(track => track.playlist == name).map(track => inside(track.path)) })))
        lists.folders = Array.from(lists.folders).concat(fresh)
        if (names.includes(saved.playlist)) saved.playlist = Array.from(lists.playlists).find(list => list.name == nameOf(saved.playlist))?.id ?? ""
    }

    // Paths are kept without the music folder, so it can move
    function inside(path) { return path.startsWith(root.folder + "/") ? path.slice(root.folder.length + 1) : path }
    function outside(path) { return path.startsWith("/") ? path : root.folder + "/" + path }

    function tracksOf(id) {
        if (id == "") return tracks
        if (id.startsWith("album:")) return tracks.filter(track => track.album == id.slice(6)).sort((a, b) => (parseInt(a.track) || 999) - (parseInt(b.track) || 999) || a.path.localeCompare(b.path))
        if (id.startsWith("artist:")) return tracks.filter(track => track.artist == id.slice(7))
        const songs = id == "favorites" ? Array.from(lists.favorites) : listOf(id)?.songs ?? []
        // One that is gone from the folder is left out, and there again when it comes back
        return Array.from(songs).map(path => byPath[outside(path)]).filter(track => track)
    }

    function known(id) { return id == "" || id == "favorites" || (id.startsWith("list:") ? listOf(id) != null : tracksOf(id).length > 0) }

    // { id, name, cover, count } of everything that has the same album or artist, by name
    function groups(key, prefix) {
        const all = {}
        for (const track of tracks) {
            const name = key(track)
            if (!name) continue
            const group = all[name] ?? { id: prefix + name, name: name, cover: "", artist: track.artist, count: 0 }
            all[name] = group
            group.count++
            if (!group.cover) group.cover = track.cover
            if (group.artist != track.artist) group.artist = "Several artists"
        }
        return Object.values(all).sort((a, b) => a.name.localeCompare(b.name))
    }

    // PLAYLISTS

    function listOf(id) { return Array.from(lists.playlists).find(list => list.id == id) ?? null }

    function change(id, songs) {
        lists.playlists = Array.from(lists.playlists).map(list => list.id == id ? { id: list.id, name: list.name, songs: songs } : list)
        if (saved.playlist == id) follow()
    }

    function addList(name, paths = []) {
        const id = "list:" + Date.now().toString(36)
        lists.playlists = Array.from(lists.playlists).concat([{ id: id, name: name, songs: paths.map(inside) }])
        return id
    }
    function renameList(id, name) { lists.playlists = Array.from(lists.playlists).map(list => list.id == id ? { id: id, name: name, songs: list.songs } : list) }
    function removeList(id) {
        const at = Array.from(lists.playlists).findIndex(list => list.id == id)
        if (at < 0) return
        const list = lists.playlists[at]
        lists.playlists = Array.from(lists.playlists).filter(one => one.id != id)
        offer(list.name + " is deleted. Its songs are still there.", () => { const all = Array.from(lists.playlists); all.splice(at, 0, list); lists.playlists = all })
    }

    function addSong(id, path) {
        const songs = Array.from(listOf(id)?.songs ?? [])
        if (!songs.includes(inside(path))) change(id, songs.concat([inside(path)]))
    }
    function removeSong(id, path) {
        const songs = Array.from(listOf(id)?.songs ?? []), song = inside(path), at = songs.indexOf(song)
        if (at < 0) return
        change(id, songs.filter(one => one != song))
        offer(`${byPath[path]?.title ?? "The song"} is out of ${listOf(id).name}.`, () => { const now = Array.from(listOf(id)?.songs ?? []); now.splice(at, 0, song); change(id, now) })
    }
    // In front of another song, or to the end without one
    function moveSong(id, path, before) {
        const song = inside(path), songs = Array.from(listOf(id)?.songs ?? []).filter(one => one != song)
        songs.splice(before == "" ? songs.length : songs.indexOf(inside(before)), 0, song)
        change(id, songs)
    }
    function offer(text, back) {
        Notifications.send({ app: "Music", glyph: "music-note-2", title: "Music", body: text, button: { text: "Undo", done: "It's back", run: back } })
    }

    function liked(path) { return likes.has(inside(path)) }
    function like(path) {
        const song = inside(path)
        lists.favorites = liked(path) ? Array.from(lists.favorites).filter(one => one != song) : [song].concat(Array.from(lists.favorites))
        if (saved.playlist == "favorites") follow()
    }

    // The playing list has changed: what plays goes on, and what comes next is the new order
    function follow() {
        if (!current) return
        const path = currentPath, next = order(saved.playlist, path)
        if (next.includes(path)) { queue = next; index = next.indexOf(path) }
        // Taken out while it plays, so it stays until it ends
        else { const at = Math.min(index, next.length); next.splice(at, 0, path); queue = next; index = at }
    }

    // THE SHAPE OF THE SONG

    // 200 parts from 0 to 100, empty until it's known
    property var shape: []
    property bool wantsShape: false
    onWantsShapeChanged: measure()
    Connections { target: root; function onCurrentPathChanged() { root.shape = []; root.measure() } }
    function measure() {
        if (!wantsShape || currentPath == "" || shape.length > 0) return
        if (shaper.running) { shaper.again = true; return }
        shaper.path = currentPath
        shaper.exec(["python3", scanScript.replace("scan.py", "shape.py"), currentPath, cacheFolder])
    }
    Process {
        id: shaper
        property string path: ""
        property bool again: false
        stdout: StdioCollector { onStreamFinished: { try { const read = JSON.parse(text); if (shaper.path == root.currentPath) root.shape = read } catch (error) {} } }
        onExited: if (again) { again = false; root.measure() }
    }

    // Keeps the queue to the songs still there. The first scan picks up the song that played last, paused
    function sync() {
        const id = known(saved.playlist) ? saved.playlist : ""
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
            if (tracks.length > 0) play(known(saved.playlist) && tracksOf(saved.playlist).length > 0 ? saved.playlist : "")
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
