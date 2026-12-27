pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// Updates of the shell, the system and the AUR, through scripts/updates.sh. It looks at login and every 6 hours. The bar
// shows a black square until they are installed, and nothing installs before Update is pressed
Singleton {
    id: root

    // Each { from, name, old, next, size }, the shell first
    property var list: []
    // What a new version of the shell brings, one line each
    property var changes: []
    property bool failed: false
    property var checked: null
    readonly property int count: list.length
    readonly property bool looking: checker.running
    readonly property var shell: list.find(one => one.from == "shell") ?? null
    readonly property real size: list.reduce((sum, one) => sum + one.size, 0)
    // What only the next start of the computer uses
    readonly property bool restarts: list.some(one => /^(linux|kernel|systemd|glibc|mesa|nvidia|vulkan|hyprland|dbus|.*-ucode|qt6-(base|qtbase|declarative|qtdeclarative|wayland|qtwayland)|quickshell)/.test(one.name))

    property bool running: false
    // What is worked on: system, aur or shell
    property string part: ""
    property string log: ""
    // How the last one ended: { how, parts, before, after }
    property var result: null
    // Since the last start of the computer
    property bool restartDue: false

    readonly property string version: versionFile.text().trim()
    readonly property string script: Quickshell.shellPath("scripts/updates.sh")
    readonly property string folder: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/szatomi"

    // How far it is and what it does, from what the package manager says
    readonly property var progress: {
        const lines = log.split("\n")
        if (part == "shell") return { value: 0.9, text: "Putting the new shell in place" }
        for (let i = lines.length - 1; i >= 0; i--) {
            const step = lines[i].match(/^\s*[\[(]\s*(\d+)\/(\d+)[\])]\s+(\w+)/)
            if (step && !/^(checking|loading)/.test(step[3])) return { value: 0.5 + 0.4 * step[1] / step[2], text: `Installing ${Number(step[1])} of ${step[2]}` }
            if (/^==> /.test(lines[i])) return { value: 0.85, text: "Building a package from the AUR" }
        }
        const got = lines.filter(line => /downloading\.\.\.$/.test(line)).length
        return got > 0 ? { value: 0.5 * Math.min(1, got / Math.max(1, count)), text: "Downloading" } : { value: 0.02, text: part == "aur" ? "Looking through the AUR" : "Getting ready" }
    }

    function look() { if (!checker.running && !running) checker.running = true }
    function install() {
        // A test installs only in the closed box, where the package tools are stand-ins
        if (running || count == 0 || Power.test && Quickshell.env("SZATOMI_BOX") != "1") return
        result = null
        log = ""
        part = "system"
        running = true
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$1\"; if [ $2 = true ]; then touch \"$1/restart-later\"; else rm -f \"$1/restart-later\"; fi", "sh", Settings.runtime, String(restarts)])
        // On its own, because the shell starts again in the middle of it
        Quickshell.execDetached([script, "install"].concat([...new Set(list.map(one => one.from))]))
        patience.restart()
    }

    FileView { id: versionFile; path: Quickshell.shellPath("VERSION"); blockLoading: true }

    Process {
        id: checker
        command: [root.script, "check"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = [], news = []
                let broken = false
                for (const line of text.split("\n")) {
                    const [from, name, old, next, size] = line.split("\t")
                    if (from == "failed") broken = true
                    else if (from == "change") news.push(name)
                    else if (next) found.push({ from: from, name: name, old: old, next: next, size: Number(size) || 0 })
                }
                root.failed = broken
                root.checked = new Date()
                // Without internet the ones that were found before stay
                if (broken && found.length == 0) return
                root.list = found
                root.changes = news
                root.tell()
            }
        }
    }

    // One notification for each version of the shell. Packages are new every day, for them the square is enough
    function tell() {
        if (!shell || Settings.value("updateTold") == shell.next) return
        Settings.set("updateTold", shell.next)
        Notifications.send({ app: "Updates", glyph: "arrow-sync", title: `szatomi shell ${shell.next} is here`, body: changes[0] ?? "", button: { text: "Show", opens: true, run: () => Shortcuts.triggered("updates") } })
    }

    Timer { interval: 20000; running: Settings.updateChecks && !Power.test; onTriggered: root.look() }
    Timer { interval: 6 * 3600 * 1000; repeat: true; running: Settings.updateChecks && !Power.test; onTriggered: root.look() }

    // What the installing says. It may have been started by the shell before this one
    Process {
        id: reader
        running: true
        command: ["sh", "-c", `
            IFS= read -r now < "$1/update" 2>/dev/null
            case $now in running*) grep -qa updates.sh "/proc/$(cat "$1/update.pid")/cmdline" 2>/dev/null || now=stopped;; esac
            case $now in running*|"") ;; *) mv "$1/update" "$1/update.last" 2>/dev/null;; esac
            # Failed ones don't need a restart
            case $now in done*) [ ! -e "$2/restart-later" ] || mv "$2/restart-later" "$2/restart-now";; esac
            [ ! -e "$2/restart-now" ] || echo restart
            printf 'now\\t%s\\n' "$now"; tail -c 30000 "$1/update.log" 2>/dev/null`, "sh", root.folder, Settings.runtime]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n")
                if (lines[0] == "restart") { root.restartDue = true; lines.shift() }
                const [, how, parts, before, after] = (lines.shift() ?? "").split("\t")
                root.log = lines.join("\n").trim()
                if (how == "running") { root.running = true; root.part = parts; patience.stop() }
                else if (how) root.ended(how, parts ?? "", before, after)
            }
        }
    }
    Timer { interval: 500; repeat: true; running: root.running; onTriggered: reader.running = true }
    // It never began
    Timer { id: patience; interval: 10000; onTriggered: if (root.running) root.ended("stopped", "", root.version, root.version) }

    function ended(how, parts, before, after) {
        running = false
        patience.stop()
        result = { how: how, parts: parts.split(" "), before: before, after: after }
        if (how == "done") list = []
        const said = words()
        if (how != "cancelled") Notifications.send({ app: "Updates", glyph: how == "done" ? "checkmark" : "warning", title: said.title, body: said.body, urgent: how != "done", button: how == "done" ? null : { text: "Details", opens: true, run: () => Shortcuts.triggered("updates") } })
        look()
    }
    function words() {
        if (!result) return null
        const { how, parts, before, after } = result
        if (how == "done") return { title: "Everything is updated", body: [after != before ? `The shell is now ${after}.` : "", restartDue ? "Restart the computer to use all of it." : ""].filter(one => one).join(" ") }
        if (how == "cancelled") return { title: "Nothing was installed", body: "The password prompt was closed." }
        if (parts.includes("shell")) return { title: "The new shell didn't work", body: `You have ${after || version} again, as before.` }
        if (parts.includes("changed")) return { title: "The shell wasn't updated", body: "Some of its files were changed by hand. Details names them." }
        if (parts.includes("unreached")) return { title: "The shell wasn't updated", body: "There may be no internet. Try it again later." }
        return { title: "The update didn't finish", body: how == "stopped" ? "It was stopped in the middle. Try it again." : parts.includes("system") ? "The system said no. Details has the reason." : "A package from the AUR couldn't be built." }
    }

    // Tells scripts/updates.sh that this version works
    Timer { interval: 3000; running: true; onTriggered: Quickshell.execDetached(["sh", "-c", "mkdir -p \"$1\" && printf %s \"$2\" > \"$1/alive\"", "sh", Settings.runtime, root.version]) }
}
