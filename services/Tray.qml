pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.SystemTray

// The apps that run in the background, as { item, entry, name, icon, wants, about }. `about` has the process behind one,
// which Quickshell doesn't say, so it comes from tray.py
Singleton {
    id: root

    readonly property string script: decodeURIComponent(Qt.resolvedUrl("tray.py").toString().replace(/^file:\/\//, ""))
    property var found: []

    readonly property var apps: {
        // Several can have the same names, so each takes the next one that fits
        const left = found.slice()
        return SystemTray.items.values.map(item => {
            const at = left.findIndex(one => one.id == item.id && one.title == item.title && one.tip == item.tooltipTitle)
            const about = at < 0 ? null : left.splice(at, 1)[0]
            // Electron and Qt make up an id that says nothing
            const words = [/^(chrome_status_icon|StatusNotifierItem)/.test(item.id) ? "" : item.id, item.title, item.tooltipTitle, about?.program ?? ""].filter(word => word != "")
            const entry = words.reduce((known, word) => known ?? Apps.findEntry(word), null)
            return {
                item: item, entry: entry, about: about,
                name: entry?.name ?? (item.title || item.tooltipTitle || about?.program || item.id),
                icon: entry && Quickshell.iconPath(entry.icon, true) || iconOf(item),
                wants: item.status == Status.NeedsAttention
            }
        }).sort((a, b) => a.name.localeCompare(b.name))
    }
    // A name that no icon has would show as a broken picture
    function iconOf(item) {
        const name = item.icon.match(/^image:\/\/icon\/([^?]*)$/)
        return name || item.icon == "" ? Quickshell.iconPath(name?.[1] ?? "", "application-x-executable") : item.icon
    }
    readonly property bool wants: apps.some(app => app.wants)

    // Asked again whenever one comes, goes or changes its name
    readonly property string names: SystemTray.items.values.map(item => [item.id, item.title, item.tooltipTitle].join()).join("|")
    onNamesChanged: later.restart()
    Timer { id: later; interval: 300; onTriggered: if (finder.running) restart(); else finder.exec(["python3", root.script]) }
    Process {
        id: finder
        stdout: StdioCollector { onStreamFinished: { try { root.found = JSON.parse(text) } catch (error) {} } }
    }
    // Apps that were there before the shell. The shell has to be known as the tray first
    Timer { running: true; interval: 2000; onTriggered: finder.exec(["python3", root.script, "adopt"]) }

    // Its window if it has one. Otherwise the app is asked to show itself, and one that can't is started again, which
    // brings up what is already running
    function open(app) {
        const window = Hyprland.toplevels.values.find(window => app.about && window.lastIpcObject?.pid == app.about.pid)
            ?? Hyprland.toplevels.values.find(window => app.entry && Apps.findEntry(window.wayland?.appId || "-") == app.entry)
        if (window) Spaces.focus(window)
        else if (!app.about) app.item.activate()
        else {
            opener.entry = app.entry
            opener.exec(["python3", script, "open", app.about.service, app.about.path])
        }
    }
    Process {
        id: opener
        property var entry: null
        onExited: code => { if (code != 0 && entry) Apps.launch(entry) }
    }

    // An app's own way to quit, which the panel has a button for
    function quits(entry) { return !entry.isSeparator && !entry.hasChildren && /^(quit|exit|kilép)|(kilépés|elhagyása|bezárása)$/i.test(entry.text) }
    function quit(app, own) {
        if (own) own.triggered()
        else if (app.about?.pid > 1) Quickshell.execDetached(["kill", app.about.pid])
    }
}
