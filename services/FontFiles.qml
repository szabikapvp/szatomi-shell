pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// The fonts of this computer, and new ones that were downloaded. Installing copies them into the user's fonts folder.
// A removed one is only moved aside, so it can come back
Singleton {
    id: root

    readonly property string folder: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/fonts"
    readonly property string aside: Quickshell.statePath("removed-fonts")
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("fonts.sh").toString().replace(/^file:\/\//, ""))

    // { family, styles, files, own }, and those not installed yet: { family, styles, files }
    property var installed: []
    property var found: []
    property bool looked: false
    property bool installing: false
    readonly property bool busy: lister.running || finder.running || installing

    function families(text) {
        const all = {}
        for (const line of text.trim().split("\n")) {
            const [family, style, file] = line.split("\t")
            if (!file) continue
            const one = all[family] ?? (all[family] = { family: family, styles: [], files: [] })
            if (!one.styles.includes(style)) one.styles.push(style)
            if (!one.files.includes(file)) one.files.push(file)
        }
        return Object.values(all).sort((a, b) => a.family.localeCompare(b.family))
    }

    function refresh() { lister.running = true }

    // Looks in Downloads, or at the files that were dropped on the window
    function look(files) {
        finder.command = [script, "find", Quickshell.cachePath("fonts")].concat(files ?? [])
        finder.running = true
    }

    function install(fonts) {
        installing = true
        installer.names = fonts.map(font => font.family)
        installer.command = [script, "install", folder].concat(...fonts.map(font => font.files))
        installer.running = true
    }

    function remove(font) {
        const place = aside + "/" + Date.now()
        Quickshell.execDetached([script, "move", place].concat(font.files))
        later.restart()
        Notifications.send({ app: "Fonts", glyph: "text-font", title: "Fonts", body: font.family + " is removed.",
            button: { text: "Undo", done: "It's back", run: () => { Quickshell.execDetached([script, "back", place]); later.restart() } } })
    }

    Timer { id: later; interval: 700; onTriggered: root.refresh() }

    Process {
        id: lister
        command: [root.script, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.installed = root.families(text).map(font => Object.assign(font, { own: font.files.every(file => file.startsWith(root.folder)) }))
                root.looked = true
            }
        }
    }
    Process {
        id: finder
        stdout: StdioCollector { onStreamFinished: root.found = root.families(text).filter(font => !root.installed.some(one => one.family == font.family)) }
    }
    Process {
        id: installer
        property var names: []
        onExited: code => {
            root.installing = false
            if (code == 0) root.found = root.found.filter(font => !names.includes(font.family))
            root.refresh()
        }
    }
}
