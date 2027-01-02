pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config
import "launcher"
import "launcher/Calculator.js" as Calculator
import "../config/SettingsSchema.js" as Schema

// Finds everything the launcher shows. A result is { key, glyph, icon, name, kind, large, sure, actions }, and an action
// is { text, keys, run }. The first action is Enter's. `stays` keeps the panel open afterwards
Singleton {
    id: root

    property string query: ""
    readonly property string words: query.trim()
    readonly property var commands: Commands {}

    property var files: []
    property string filesFor: ""

    // Files are still being looked for, so more can come
    function wantsFiles() { return words.length >= 2 && Settings.launcherFiles && !words.startsWith(">") }
    // A function, because while `found` changes the properties beside it may still be the old ones
    function looking() { return wantsFiles() && filesFor != words }
    readonly property bool searching: looking()

    readonly property var found: words == "" ? [] : find(words)
    // Nothing yet: what was there stays until it's sure, but Enter doesn't press it anymore
    readonly property bool old: searching && found.length == 0
    property var results: []
    property bool nothing: false
    function settle() { if (looking() && found.length == 0) return; results = found; nothing = words != "" && found.length == 0 }
    onFoundChanged: settle()
    onOldChanged: settle()

    onQueryChanged: { if (wantsFiles()) typing.restart(); else { typing.stop(); files = []; filesFor = "" } }
    // Files take a moment, so they come when you stop typing
    Timer { id: typing; interval: 90; onTriggered: { finder.running = false; finder.words = root.words; finder.running = true } }
    Process {
        id: finder
        property string words: ""
        command: ["sh", decodeURIComponent(Qt.resolvedUrl("launcher/files.sh").toString().replace(/^file:\/\//, "")), Quickshell.env("HOME"), words]
        stdout: StdioCollector { onStreamFinished: if (finder.words == root.words) { root.files = text.split("\n").filter(line => line != ""); root.filesFor = root.words } }
    }

    function copy(text) {
        Quickshell.execDetached(["wl-copy", "--", text])
    }
    function terminal(folder) { Quickshell.execDetached({ command: Settings.terminal, workingDirectory: folder }) }

    function appResult(entry) {
        return { key: "app:" + entry.id, icon: entry.icon, glyph: "app-generic", name: entry.name, kind: "App", actions: [
            { text: "Open", keys: ["Enter"], run: () => { Apps.launch(entry); Habits.note("app:" + entry.id) } }
        ].concat(Array.from(entry.actions).slice(0, 1).map(action => ({ text: action.name, keys: ["Ctrl", "Enter"], run: () => action.execute() }))) }
    }

    function pathResult(path) {
        const folder = path.endsWith("/")
        const full = Quickshell.env("HOME") + "/" + path.replace(/\/$/, "")
        const parent = full.slice(0, full.lastIndexOf("/"))
        return { key: "file:" + path, glyph: folder ? "folder" : "document", name: full.split("/").pop(), detail: "~/" + path.split("/").slice(0, folder ? -2 : -1).join("/"), kind: folder ? "Folder" : "File", actions: [
            { text: "Open", keys: ["Enter"], run: () => Quickshell.execDetached(["xdg-open", full]) },
            folder ? { text: "Open in terminal", keys: ["Ctrl", "Enter"], run: () => terminal(full) } : { text: "Show in folder", keys: ["Ctrl", "Enter"], run: () => Quickshell.execDetached(["xdg-open", parent]) },
            { text: "Copy path", keys: ["Ctrl", "C"], run: () => copy(full) }
        ] }
    }

    function projectResult(project, name) {
        return { key: "project:" + project.path, glyph: "folder", name: name ?? project.name, kind: "Project", actions: [
            { text: "Open", keys: ["Enter"], run: () => { terminal(project.path); Habits.note("project:" + project.path) } },
            { text: "Open folder", keys: ["Ctrl", "Enter"], run: () => Quickshell.execDetached(["xdg-open", project.path]) },
            { text: "Copy path", keys: ["Ctrl", "C"], run: () => copy(project.path) }
        ] }
    }

    function commandResult(entry) {
        return { key: "command:" + entry.words, glyph: entry.glyph, name: "> " + entry.words, kind: "Command", sure: entry.sure ?? "", actions: [
            { text: "Run", keys: ["Enter"], stays: entry.stays ?? false, run: () => { Apps.count(">" + entry.words); entry.run() } }
        ] }
    }

    readonly property var pages: Schema.pages.map(page => ({ page: page, words: [page.name].concat(page.words ?? []) }))

    function askResult(text) {
        if (!Assistant.ready) return { key: "get", glyph: "sparkle", name: Assistant.progress >= 0 ? `Getting the assistant, ${Math.round(Assistant.progress * 100)}%` : "Get the assistant" + (Assistant.size ? ", " + Assistant.size : ""), kind: "Assistant", actions: [
            { text: "Get", keys: ["Enter"], stays: true, run: () => Assistant.get() }] }
        return { key: "ask", glyph: "sparkle", name: "Ask", detail: text, kind: "Assistant", actions: [{ text: "Ask", keys: ["Enter"], stays: true, asks: true, run: () => Assistant.ask(text) }] }
    }

    function find(text) {
        const lower = text.toLowerCase()
        if (lower.startsWith(">")) return commands.search(lower.slice(1).trim()).map(commandResult)

        const found = []
        const timer = Calculator.timer(text)
        if (timer) found.push({ key: "timer", glyph: "hourglass", name: `Timer for ${Timers.text(timer.minutes * 60000)}` + (timer.name ? ", " + timer.name : ""), kind: "Timer", actions: [
            { text: "Start", keys: ["Enter"], run: () => Timers.start(timer.minutes, timer.name) }] })

        const number = Calculator.calculate(text)
        if (number) {
            const said = Calculator.format(number.value) + (number.unit.startsWith("°") ? number.unit : number.unit ? " " + number.unit : "")
            found.push({ key: "number", glyph: "calculator", name: said, large: true, kind: "Calculation", actions: [
                { text: "Copy", keys: ["Enter"], run: () => copy(said.replace(/ (?=\d)/g, "")) }] })
        }

        const asks = Settings.assistant && text.endsWith("?") && text.length > 3
        if (asks) found.push(askResult(text))

        // Names that start with the words come first, then a word in the name or a keyword of a page, then the rest.
        // Hyphens don't count, and files come after what the computer itself can do
        const plain = name => name.toLowerCase().replace(/-/g, "")
        const typed = plain(lower)
        const near = name => plain(name).startsWith(typed) ? 0 : plain(name).split(/\s+/).some(word => word.startsWith(typed)) ? 10 : 20
        const apps = Apps.search(lower).filter(entry => lower.length > 1 || near(entry.name) < 20).map(entry => ({ order: near(entry.name), result: appResult(entry) }))
        const settings = pages.filter(one => lower.length > 1 && one.words.some(word => plain(word).includes(typed)))
            .map(one => ({ order: Math.min(near(one.page.name), ...one.words.map(word => Math.max(10, near(word)))) + 2, result: { key: "page:" + one.page.id, glyph: one.page.icon, name: one.page.name, kind: "Settings", actions: [{ text: "Open", keys: ["Enter"], run: () => Panels.settings(one.page.id) }] } }))
        const projects = Projects.list.filter(project => plain(project.name).includes(typed)).map(project => ({ order: near(project.name) + 3, result: projectResult(project) }))
        const runs = lower.length > 1 ? commands.search(lower).map(entry => ({ order: near(entry.words) + 4, result: commandResult(entry) })) : []
        const known = projects.map(project => project.result.key.slice(8) + "/")
        const paths = files.filter(path => plain(path.replace(/\/$/, "").split("/").pop()).includes(typed) && !known.includes(Quickshell.env("HOME") + "/" + path)).map((path, i) => ({ order: Math.max(10, near(path.replace(/\/$/, "").split("/").pop())) + 6 + i / 100, result: pathResult(path) }))

        // The order stays when two are equal, so what is launched most stays ahead
        const list = apps.slice(0, 12).concat(settings.slice(0, 4), projects.slice(0, 4), runs.slice(0, 4), paths)
            .map((one, i) => Object.assign(one, { i: i })).sort((a, b) => a.order - b.order || a.i - b.i).map(one => one.result)
        found.push(...list)
        if (Settings.assistant && found.length == 0 && !looking() && text.length > 2) found.push(askResult(text))
        return found
    }

    // BEFORE YOU TYPE

    property var suggestions: []
    property string link: ""

    // Looked up when the panel opens, so nothing changes under your fingers
    function prepare() {
        query = ""
        link = ""
        clip.running = Settings.launcherSuggestions
        Assistant.look()
        Projects.look()
        suggest()
    }

    // The link you just copied, if it is one
    Process {
        id: clip
        command: ["sh", "-c", "timeout 2 wl-paste -n -t text/plain 2>/dev/null | head -c 2000"]
        stdout: StdioCollector {
            onStreamFinished: {
                const text = this.text.trim()
                if (/^https?:\/\/[^\s]+$/.test(text) && text != root.opened) { root.link = text; root.suggest() }
            }
        }
    }
    property string opened: ""

    function suggest() {
        if (!Settings.launcherSuggestions) { suggestions = []; return }
        const rows = []
        if (link != "") {
            const url = link
            rows.push({ key: "link", glyph: "link", name: "Open the copied link", kind: url.replace(/^https?:\/\/(www\.)?/, "").split("/")[0], actions: [
                { text: "Open", keys: ["Enter"], run: () => { opened = url; Qt.openUrlExternally(url) } }] })
        }
        const device = Bluetooth.enabled ? Bluetooth.devices.filter(one => one.paired && !one.connected).map(one => ({ one: one, much: Habits.now("device:" + one.address) })).sort((a, b) => b.much - a.much)[0] : null
        if (device?.much >= 2) rows.push({ key: "device", glyph: Bluetooth.deviceIcon(device.one), name: "Connect " + device.one.name, kind: "", actions: [{ text: "Connect", keys: ["Enter"], run: () => Bluetooth.connectDevice(device.one) }] })

        const project = Projects.list.map(one => ({ one: one, last: Habits.last["project:" + one.path] ?? 0 })).sort((a, b) => b.last - a.last)[0]
        if (project && project.last > 0 && Date.now() - project.last < 7 * 86400000 && new Date(project.last).toDateString() != new Date().toDateString())
            rows.push(projectResult(project.one, "Back to " + project.one.name))

        // An app that belongs to this hour and isn't open
        const app = Object.keys(Habits.counts).filter(key => key.startsWith("app:")).map(key => ({ id: key.slice(4), much: Habits.now(key) }))
            .filter(one => one.much >= 3 && !Apps.isOpen(one.id)).sort((a, b) => b.much - a.much)[0]
        const entry = app ? DesktopEntries.byId(app.id) : null
        if (entry) rows.push(Object.assign(appResult(entry), { name: "Open " + entry.name, kind: "" }))
        suggestions = rows.slice(0, 3)
    }
}
