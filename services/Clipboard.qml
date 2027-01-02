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
    // { id, kind: "text" | "picture" | "files", text, time, pinned }, the pinned ones first. Saved with the newest first, and
    // that order counts, not the time: the clock can jump back
    readonly property var entries: list().filter(entry => entry.pinned).concat(list().filter(entry => !entry.pinned))
    function list() { return Array.from(saved.entries ?? []) }
    readonly property var recentEmoji: saved.emoji

    FileView {
        id: file
        path: Quickshell.statePath("clipboard.json")
        blockLoading: true
        printErrors: false
        onAdapterUpdated: Qt.callLater(file.writeAdapter)
        adapter: JsonAdapter { id: saved; property var entries: []; property var emoji: [] }
    }
    Component.onCompleted: {
        file.text()
        watcher.running = true
        // Halves of what was being read when the computer went off
        Quickshell.execDetached(["find", folder, "-name", ".new.*", "-mmin", "+2", "-delete"])
    }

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
    // The entry that can be pasted now, empty when it's something that isn't remembered
    property string current: ""
    // When the last thing was copied, and by its id everything since the start. Each is read on its own, so a large one
    // can arrive after what was copied later
    property double newest: 0
    property var heard: ({})
    function hear(line) {
        const [kind, when, id] = line.split(" ", 3), at = Number(when)
        if (at < newest) { if (id) remember(line, kind, id, at); return }
        newest = at
        closed.stop()
        // An emoji on its way into a window. It's marked as secret, so no program remembers it
        if (kind == "secret" && giving) return
        if (kind != "gone") { back.stop(); current = id ?? "" }
        if (kind == "secret" || kind == "cleared") { secret = true; if (kind == "secret") say(); return }
        if (kind == "gone") { closed.restart(); return }
        if (!id) return
        secret = false
        if (remember(line, kind, id, at)) say()
    }
    function remember(line, kind, id, at) {
        // Lines are joined by a sign nobody types, and the last letter may be cut in half
        const text = line.split(" ").slice(3).join(" ").replace(/\x1f/g, "\n").replace(/\ufffd+$/, "")
        if (kind == "text" && text.trim() == "") { forget([id]); return false }
        if (heard[id] > at) return false
        heard[id] = at
        const old = list(), known = old.find(entry => entry.id == id), rest = old.filter(entry => entry.id != id)
        // Behind what was copied after it
        const place = rest.map(entry => heard[entry.id] > at).lastIndexOf(true) + 1
        keep(rest.slice(0, place).concat([{ id: id, kind: kind, text: text, time: Date.now(), pinned: known?.pinned ?? false }], rest.slice(place)))
        return true
    }

    // The program that had it was closed. It's offered again, so it can still be pasted. A program that copies a second
    // time also takes the first away for a moment, and what comes then must stay
    Timer {
        id: closed
        interval: 300
        onTriggered: if (!root.secret && root.list().length > 0) root.offer(root.list()[0], "wl-paste -l > /dev/null 2>&1 ||")
    }

    function keep(all) {
        const gone = all.filter(entry => !entry.pinned).slice(most)
        saved.entries = all.filter(entry => !gone.includes(entry))
        forget(gone.map(entry => entry.id))
    }
    function forget(ids) { if (ids.length > 0) Quickshell.execDetached(["rm", "-f", "--"].concat(ids.map(id => folder + "/" + id))) }

    function pin(entry) { saved.entries = list().map(one => one.id == entry.id ? Object.assign({}, one, { pinned: !one.pinned }) : one) }
    function remove(entry) {
        const was = list()[0]?.id == entry.id
        saved.entries = list().filter(one => one.id != entry.id)
        forget([entry.id])
        if (was) Quickshell.execDetached(["wl-copy", "--clear"])
    }

    function copy(entry) { offer(entry, "") }
    function offer(entry, unless) {
        hush()
        const type = entry.kind == "picture" ? entry.text : entry.kind == "files" ? "text/uri-list" : "text/plain"
        Quickshell.execDetached(["sh", "-c", unless + " wl-copy --type \"$1\" < \"$2\"", "sh", type, folder + "/" + entry.id])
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
            resting.restart()
        }
    }

    // EMOJI

    property var signs: null
    FileView { id: signList; path: decodeURIComponent(Qt.resolvedUrl("../assets/emoji.json").toString().replace(/^file:\/\//, "")); preload: false; blockLoading: true }
    // The list is only read once somebody wants it
    function loadSigns() { if (!signs) signs = JSON.parse(signList.text()) }

    function useSign(sign) {
        saved.emoji = [sign].concat(Array.from(saved.emoji).filter(one => one[0] != sign[0])).slice(0, 22)
        back.stop()
        waiting = waiting.concat([sign[0]])
        if (!giving) give()
    }
    // Several clicked quickly go in one after the other, each once the window had time to read the one before
    property var waiting: []
    // The keys go to whoever has the keyboard, so a panel that stays open lets go of it for that long
    readonly property bool giving: giver.running || presser.running || resting.running
    function give() {
        hush()
        giver.command = ["sh", "-c", "wl-copy --sensitive -- \"$1\" > /dev/null 2>&1", "sh", waiting[0]]
        waiting = waiting.slice(1)
        giver.running = true
    }
    Process { id: giver; onExited: root.paste() }
    Timer { id: resting; interval: 120; onTriggered: if (root.waiting.length > 0) root.give(); else back.restart() }
    // What was copied before comes back, once even a slow window has read the emoji
    Timer {
        id: back
        interval: 1000
        onTriggered: {
            const entry = root.list().find(one => one.id == root.current)
            if (entry) root.offer(entry, ""); else Quickshell.execDetached(["wl-copy", "--clear"])
        }
    }
}
