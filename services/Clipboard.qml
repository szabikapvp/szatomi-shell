pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

import qs.config

// Remembers the last 100 things that were copied, also after a restart, and what is pinned for good. What a password
// manager marks as secret is never written down
Singleton {
    id: root

    readonly property int most: 100
    readonly property string folder: Quickshell.statePath("clipboard")
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("clipboard-watch.sh").toString().replace(/^file:\/\//, ""))
    // { id, kind: "text" | "picture" | "files", text, time, pinned }, the pinned ones first, then the newest
    readonly property var entries: Array.from(saved.entries).sort((a, b) => (b.pinned ?? false) - (a.pinned ?? false) || b.time - a.time)
    readonly property var recentEmoji: saved.emoji

    FileView {
        id: file
        path: Quickshell.statePath("clipboard.json")
        blockLoading: true
        printErrors: false
        onAdapterUpdated: Qt.callLater(file.writeAdapter)
        adapter: JsonAdapter { id: saved; property var entries: []; property var emoji: [] }
    }
    Component.onCompleted: { file.text(); watcher.running = true }

    Process {
        id: watcher
        command: ["setpriv", "--pdeathsig", "TERM", "wl-paste", "--watch", root.script, root.folder]
        stdout: SplitParser { onRead: line => root.hear(line) }
        onExited: again.restart()
    }
    Timer { id: again; interval: 2000; onTriggered: watcher.running = true }

    // What the shell puts there itself is said by the place that did it
    property double hushed: 0
    function hush() { hushed = Date.now() }
    function say() { if (Popups.settled && Date.now() - hushed > 1500) Popups.state("clipboard", "Copied", true) }

    property bool secret: false
    function hear(line) {
        const [kind, id] = line.split(" ", 2)
        if (kind == "secret" || kind == "cleared") { secret = true; if (kind == "secret") say(); return }
        // The program that had it was closed. It's offered again, so it can still be pasted
        if (kind == "gone") { if (!secret && saved.entries.length > 0) copy(Array.from(saved.entries).sort((a, b) => b.time - a.time)[0]); return }
        if (!id) return
        secret = false
        // Lines are joined by a sign nobody types, and the last letter may be cut in half
        const text = line.slice(kind.length + id.length + 2).replace(/\x1f/g, "\n").replace(/\ufffd+$/, "")
        if (kind == "text" && text.trim() == "") { forget([id]); return }
        const old = Array.from(saved.entries), known = old.find(entry => entry.id == id)
        keep([{ id: id, kind: kind, text: text, time: Date.now(), pinned: known?.pinned ?? false }].concat(old.filter(entry => entry.id != id)))
        say()
    }

    function keep(list) {
        const free = list.filter(entry => !entry.pinned).sort((a, b) => b.time - a.time)
        const gone = free.slice(most)
        saved.entries = list.filter(entry => !gone.includes(entry))
        forget(gone.map(entry => entry.id))
    }
    function forget(ids) { if (ids.length > 0) Quickshell.execDetached(["rm", "-f", "--"].concat(ids.map(id => folder + "/" + id))) }

    function pin(entry) { saved.entries = Array.from(saved.entries).map(one => one.id == entry.id ? Object.assign({}, one, { pinned: !one.pinned }) : one) }
    function remove(entry) {
        const was = Array.from(saved.entries).sort((a, b) => b.time - a.time)[0]?.id == entry.id
        saved.entries = Array.from(saved.entries).filter(one => one.id != entry.id)
        forget([entry.id])
        if (was) Quickshell.execDetached(["wl-copy", "--clear"])
    }

    function copy(entry) {
        hush()
        const type = entry.kind == "picture" ? entry.text : entry.kind == "files" ? "text/uri-list" : "text/plain"
        Quickshell.execDetached(["sh", "-c", "wl-copy --type \"$1\" < \"$2\"", "sh", type, folder + "/" + entry.id])
    }

    // Into the window that had the keyboard before. Terminals want Shift too
    function paste() { presser.restart() }
    Timer {
        id: presser
        interval: 120
        onTriggered: {
            const name = Hyprland.activeToplevel?.wayland?.appId ?? ""
            const terminal = /kitty|alacritty|foot|konsole|wezterm|ghostty|terminal|xterm/i.test(name)
            Hyprland.dispatch(`hl.dsp.send_shortcut({ mods = "${terminal ? "CTRL + SHIFT" : "CTRL"}", key = "V" })`)
        }
    }

    // EMOJI

    property var signs: null
    FileView { id: list; path: decodeURIComponent(Qt.resolvedUrl("../assets/emoji.json").toString().replace(/^file:\/\//, "")); preload: false; blockLoading: true }
    // The list is only read once somebody wants it
    function loadSigns() { if (!signs) signs = JSON.parse(list.text()) }

    function useSign(sign) {
        saved.emoji = [sign].concat(Array.from(saved.emoji).filter(one => one[0] != sign[0])).slice(0, 22)
        hush()
        Quickshell.execDetached(["wl-copy", "--", sign[0]])
        paste()
    }
}
