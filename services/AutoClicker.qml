pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

import qs.config

// Clicks a window in the background, even one on another workspace, or the screen. Wayland gives no way to click
// another app, so a small Hyprland plugin does it (autoclicker/plugin.cpp). It's built for the running Hyprland the
// first time it's needed, and again only after Hyprland updates. Loading it reloads the Hyprland config, which can
// blink the displays, so the config's start hook loads it at login and the shell only does when clicking starts
Singleton {
    id: root

    // PLUGIN

    // "" until first needed, then "building", "built" while it isn't loaded yet, "ready" or "error"
    property string pluginState: ""
    property string pluginError: ""
    readonly property bool ready: pluginState == "ready"
    // Starting has to load it first, which can blink the displays
    readonly property bool needsLoad: pluginState == "built"
    readonly property string buildScript: decodeURIComponent(Qt.resolvedUrl("autoclicker/build.sh").toString().replace(/^file:\/\//, ""))

    // CLICKING

    property bool running: false
    property int clicks: 0
    // Why clicking last stopped on its own, or why it couldn't start, shown until the next start
    property string notice: ""
    // A start asked for while the plugin was still building
    property bool startPending: false

    // Asks for the autoclicker page, when the shortcut can't start it and something needs fixing first
    signal attentionNeeded()

    // TARGET

    // Windows that can be clicked, by workspace. The shell's own windows are left out
    readonly property var windows: Hyprland.toplevels.values
        .filter(toplevel => toplevel.wayland && toplevel.wayland.appId != "org.quickshell")
        .sort((a, b) => (a.workspace?.id ?? 0) - (b.workspace?.id ?? 0))

    // Picked by app, so the choice survives restarts. The same window while it's open, otherwise any of that app's
    readonly property string target: saved.target
    readonly property bool screenTarget: target == ""
    readonly property var targetWindow: screenTarget ? null
        : windows.find(toplevel => toplevel.address == saved.targetAddress && appId(toplevel) == target)
            ?? windows.find(toplevel => appId(toplevel) == target)
            ?? null
    readonly property bool targetMissing: !screenTarget && targetWindow === null
    readonly property string targetName: screenTarget ? "Screen" : appName(target)

    readonly property bool canStart: !targetMissing && pluginState != "error"

    // OPTIONS

    readonly property string button: saved.button
    readonly property real cps: clampCps(saved.cps)
    // On the screen, clicks follow the pointer or land on a fixed point
    readonly property bool followCursor: saved.followCursor
    // Fractions of a display, by its name
    readonly property var screenPoint: saved.screenPoint ?? ({ screen: "", x: 0.5, y: 0.5 })
    readonly property var pointScreen: Quickshell.screens.find(screen => screen.name == screenPoint.screen) ?? Displays.mainScreen
    // Fractions of the window, kept for each app
    readonly property var windowPoint: saved.windowPoints[target] ?? ({ x: 0.5, y: 0.5 })
    // The window's size in the layout, which its point is measured in. Hyprland only tells it when asked
    readonly property var targetSize: targetWindow?.lastIpcObject?.size ?? null

    onTargetWindowChanged: refreshSize()

    function refreshSize() {
        if (targetWindow) Hyprland.refreshToplevels()
    }

    FileView {
        id: file

        path: Quickshell.statePath("autoclicker.json")
        // Deferred, since writing right away drops further changes made in the same tick
        onAdapterUpdated: Qt.callLater(file.writeAdapter)

        adapter: JsonAdapter {
            id: saved

            property string target: ""
            property string targetAddress: ""
            property string button: "left"
            property real cps: Settings.autoClickerDefaultCps
            property bool followCursor: true
            property var screenPoint: null
            property var windowPoints: ({})
        }
    }

    // Choosing anything while clicking carries on with it right away
    function setTarget(toplevel) {
        saved.target = toplevel ? appId(toplevel) : ""
        saved.targetAddress = toplevel?.address ?? ""
        notice = ""
        if (running) Qt.callLater(apply)
    }

    function setButton(value) {
        saved.button = value
        if (running) Qt.callLater(apply)
    }

    function setCps(value) {
        saved.cps = clampCps(value)
        if (running) Qt.callLater(apply)
    }

    function setFollowCursor(value) {
        saved.followCursor = value
        if (running) Qt.callLater(apply)
    }

    // x and y as fractions of the window, or of the display for the screen
    function setPoint(x, y, screen) {
        const point = { x: clamp(x, 0, 1), y: clamp(y, 0, 1) }
        if (screenTarget) saved.screenPoint = Object.assign(point, { screen: screen?.name ?? pointScreen?.name ?? "" })
        else {
            const points = Object.assign({}, saved.windowPoints)
            points[target] = point
            saved.windowPoints = points
        }
        if (running) Qt.callLater(apply)
    }

    // PICKING ON SCREEN

    // A point is being picked on the displays themselves, which the control center steps aside for
    property bool picking: false

    function pickOnScreen() {
        picking = true
    }

    function finishPick(screen, x, y) {
        saved.followCursor = false
        setPoint(x, y, screen)
        picking = false
    }

    function cancelPick() {
        picking = false
    }

    // STARTING AND STOPPING

    function toggle() {
        if (running) stop()
        else start()
    }

    function start() {
        if (!canStart) {
            attentionNeeded()
            return
        }
        notice = ""
        if (!ready) {
            startPending = true
            loadPlugin()
            return
        }
        startPending = false
        if (!running) clicks = 0
        running = true
        apply()
    }

    function stop() {
        startPending = false
        if (!running) return
        running = false
        send(["hyprctl", "autoclicker", "stop"])
    }

    // Hands the current choices to the plugin
    function apply() {
        if (!running) return
        if (targetMissing) {
            stop()
            return
        }

        const command = ["hyprctl", "autoclicker", "start", ({ left: 272, right: 273, middle: 274 })[button] ?? 272, Math.round(1e6 / cps)]
        if (targetWindow) command.push("window", "0x" + targetWindow.address, windowPoint.x, windowPoint.y)
        else if (followCursor || !pointScreen) command.push("cursor")
        else command.push("point", pointScreen.x + screenPoint.x * pointScreen.width, pointScreen.y + screenPoint.y * pointScreen.height)
        send(command.map(String))
    }

    // Commands run one at a time, in order. Only the latest waiting one matters, since each sets the whole state
    property var waiting: null

    function send(command) {
        generation++
        if (control.running) waiting = command
        else control.exec(command)
    }

    Process {
        id: control

        stdout: StdioCollector {
            onStreamFinished: {
                const reply = text.trim()
                if (reply.startsWith("error") && root.running) {
                    root.running = false
                    root.notice = "Couldn't start: " + reply.replace(/^error: /, "")
                }
            }
        }

        onExited: {
            if (!root.waiting) return
            exec(root.waiting)
            root.waiting = null
        }
    }

    // STATUS

    // Bumped by every command, so a status read from before one isn't taken as current
    property int generation: 0

    Timer {
        interval: Settings.autoClickerStatusInterval
        running: root.running
        repeat: true
        onTriggered: root.readStatus()
    }

    function readStatus() {
        if (status.running) return
        status.sentAt = generation
        status.running = true
    }

    Process {
        id: status

        property int sentAt: 0

        command: ["hyprctl", "autoclicker", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                let state
                try {
                    state = JSON.parse(text)
                } catch (error) {
                    // Not loaded, which only happens to a session that started after the shell
                    if (root.running && status.sentAt == root.generation) root.running = false
                    return
                }
                // Loaded and running from before the shell restarted
                if (root.pluginState == "") root.pluginState = "ready"
                if (status.sentAt != root.generation || control.running) return
                root.running = state.running
                root.clicks = state.clicks
            }
        }
    }

    // The plugin stops by itself when the window it clicks closes
    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name != "autoclicker" || !event.data.startsWith("stopped,")) return
            root.running = false
            root.notice = event.data == "stopped,closed" ? root.targetName + " was closed." : "The mouse was moved quickly."
        }
    }

    Connections {
        target: Shortcuts

        function onTriggered(action) {
            if (action == "autoclickertoggle") root.toggle()
        }
    }

    Component.onCompleted: readStatus()

    // Nothing could stop it once the shell is gone, since the shortcut runs through it
    Component.onDestruction: if (running) Quickshell.execDetached(["hyprctl", "autoclicker", "stop"])

    // PLUGIN BUILD

    // Builds without loading, so starting later is quick. Compiling takes a few seconds after a Hyprland update
    function prepare() {
        if (pluginState == "ready" || pluginState == "built" || builder.running) return
        runBuilder(false)
    }

    function loadPlugin() {
        if (pluginState == "ready" || builder.running) return
        runBuilder(true)
    }

    function runBuilder(load) {
        pluginState = "building"
        pluginError = ""
        builder.loads = load
        builder.exec(["sh", buildScript, load ? "load" : "build"])
    }

    Process {
        id: builder

        property bool loads: false

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                const result = lines[lines.length - 1]
                root.pluginState = result != "ok" ? "error" : builder.loads ? "ready" : "built"
                root.pluginError = result == "ok" ? "" : result || "The click plugin couldn't be loaded"
                // A start asked for during a build only loads it once that's done
                if (root.startPending && root.pluginState != "error") root.start()
                else root.startPending = false
            }
        }
    }

    // NAMES

    function appId(toplevel) {
        return toplevel?.wayland?.appId ?? ""
    }

    function appName(id) {
        return Apps.findEntry(id)?.name || id
    }

    function appIcon(id) {
        return Quickshell.iconPath(Apps.findEntry(id)?.icon || id, "application-x-executable")
    }

    // HELPERS

    function clampCps(value) {
        return clamp(Number(value) || Settings.autoClickerDefaultCps, Settings.autoClickerMinCps, Settings.autoClickerMaxCps)
    }

    function clamp(value, min, max) {
        return Math.max(min, Math.min(max, value))
    }
}
