pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Notifications

import qs.config

// Every notification, from programs and from the shell itself. One at a time is a line in the bar, the rest wait for
// it. `all` is what the time panel shows until it's cleared
Singleton {
    id: root

    property var all: []
    property var queue: []
    property var line: null
    // The pointer or the keyboard is on the line, or a quick pop-up has its place, so its time stands still
    property bool held: false
    // The keyboard went to the line with its shortcut
    property bool focused: false
    readonly property bool writing: line?.phase == "reply"
    readonly property bool unseen: all.length > 0

    onWritingChanged: Popups.quiet = writing

    component Entry: QtObject {
        id: entry

        property Notification source: null
        property string app: ""
        property string title: ""
        property string body: ""
        property string icon: ""
        property string image: ""
        property string glyph: ""
        property bool urgent: false
        // Red words, and it stays until what it's about is over
        property bool red: false
        property date time: new Date()
        // What programs may still say through do not disturb: a timer and a low battery
        property bool insists: false
        // The one button of the line: { text, busy, done, run }. `busy` and `done` are what the line says afterwards
        property var button: null
        property var actions: []
        readonly property bool canReply: source?.hasInlineReply ?? false
        // How many from the same program this line stands for
        property int count: 1
        // Whose they all are: one person, or the program when it's several
        property string from: title

        // "message", then "reply", "busy", "done" or "failed"
        property string phase: "message"
        property string said: ""
        property string draft: ""

        readonly property Connections closing: Connections {
            target: entry.source
            // The program took it back
            function onClosed() { root.forget(entry) }
        }
    }

    Component { id: entryMaker; Entry {} }

    NotificationServer {
        keepOnReload: false
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        inlineReplySupported: true
        persistenceSupported: true
        onNotification: source => {
            source.tracked = true
            const entry = entryMaker.createObject(root, {
                source: source,
                app: source.appName || "Something",
                title: root.plain(source.summary),
                body: root.plain(source.body),
                icon: source.appIcon || DesktopEntries.heuristicLookup(source.desktopEntry || source.appName)?.icon || "",
                image: source.image,
                urgent: source.urgency == NotificationUrgency.Critical
            })
            entry.actions = source.actions.filter(action => action.identifier != "default").map(action => ({ text: action.text, run: () => action.invoke() }))
            entry.button = root.buttonOf(entry)
            root.add(entry)
        }
    }

    // Programs may send tags even though the shell says it doesn't read them
    function plain(text) {
        return text.replace(/<br\s*\/?>/gi, " ").replace(/<[^>]*>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&apos;|&#39;/g, "'").replace(/&amp;/g, "&").replace(/\s+/g, " ").trim()
    }

    // The thing you most likely want to do: answer, open it, or the first thing the program offers
    function buttonOf(entry) {
        if (entry.canReply) return { text: "Reply", run: () => entry.phase = "reply" }
        const source = entry.source
        const open = source.actions.find(action => action.identifier == "default")
        if (open) return { text: "Open", busy: "Opening " + entry.app, opens: true, run: () => open.invoke() }
        const first = entry.actions[0]
        return first ? { text: first.text, done: "Done", run: first.run } : null
    }

    // For the shell's own: { app, glyph, title, body, button, actions, urgent, red, insists }
    function send(values) {
        const entry = entryMaker.createObject(root, values)
        add(entry)
        return entry
    }

    function add(entry) {
        const transient = entry.source?.transient ?? false
        if (!transient) all = [entry].concat(all)
        const quiet = Settings.mutedApps.includes(entry.app) || (Settings.doNotDisturb || Live.recording || Sharing.active || Fullscreen.active()) && !entry.insists
        if (quiet) return
        Sounds.play(entry.urgent ? "urgent" : "notification")

        // Several from the same program become one line
        const same = [line].concat(queue).find(other => other && other.app == entry.app && other.phase == "message" && !entry.red && !other.red)
        if (same) {
            entry.count = same.count + 1
            entry.from = same.from == entry.title ? entry.title : entry.app
            if (same == line) { line = entry; clock = 0 }
            else queue = queue.map(other => other == same ? entry : other)
        } else if (!line) show(entry)
        // One that says the computer is about to go off doesn't wait
        else if (entry.red && line.phase == "message") { queue = [line].concat(queue); focused = false; show(entry) }
        else queue = entry.red ? [entry].concat(queue) : queue.concat([entry])
    }

    property real clock: 0

    function show(entry) {
        clock = 0
        line = entry
    }

    // The line leaves, the entry stays in the time panel
    function leave() {
        focused = false
        held = false
        const next = queue[0] ?? null
        queue = queue.slice(1)
        line = null
        if (next) nextLine.entry = next
    }

    // A moment of nothing between two lines, so it's clear that it is another one
    Timer {
        id: nextLine
        property var entry: null
        interval: 250
        running: entry != null
        onTriggered: { const next = entry; entry = null; root.line ? root.queue = [next].concat(root.queue) : root.show(next) }
    }

    readonly property real stay: !line ? 0 : line.red ? Infinity
        : line.phase == "done" ? 1500 : line.phase == "message" ? (line.urgent ? 20000 : 6000) : Infinity

    Timer {
        interval: 100
        repeat: true
        running: root.line != null && root.stay != Infinity && !root.held && !root.focused && !Popups.shown
        onTriggered: { root.clock += interval; if (root.clock >= root.stay) root.leave() }
    }

    // Gone, also from the time panel
    function dismiss(entry) {
        const source = entry.source
        forget(entry)
        source?.dismiss()
    }

    function forget(entry) {
        if (!all.includes(entry) && line != entry && !queue.includes(entry)) return
        all = all.filter(other => other != entry)
        queue = queue.filter(other => other != entry)
        if (line == entry && !["busy", "done"].includes(entry.phase)) leave()
        // The line may still show it while it answers and leaves
        entry.destroy(6000)
    }

    function clear(app) { all.filter(entry => app === undefined || entry.app == app).forEach(dismiss) }

    // The line answers in its own place, so you know it worked without looking elsewhere
    function press(entry) {
        const button = entry.button
        if (!button) return
        if (button.text == "Reply") { button.run(); return }
        if (button.busy) say(entry, "busy", button.busy)
        else if (button.done) say(entry, "done", button.done)
        button.run()
        if (button.opens) opening.restart()
        else if (!button.busy && !button.done && line == entry) leave()
    }

    function say(entry, phase, words) {
        entry.phase = phase
        entry.said = words
        clock = 0
        // The keyboard is done with it, unless there's something to try again
        if (phase != "failed") focused = false
    }

    function reply(entry, text) {
        if (text.trim() == "") return
        entry.draft = text
        // The program doesn't answer whether it was sent, so all that can fail is that it's gone
        if (!entry.source) { say(entry, "failed", "Couldn't send."); return }
        say(entry, "done", "Sent")
        entry.source.sendInlineReply(text)
        all = all.filter(other => other != entry)
    }

    // The line leaves when the window is there, or after three seconds when it already was
    Timer { id: opening; interval: 3000; onTriggered: if (root.line?.phase == "busy") root.leave() }
    Connections {
        target: Hyprland
        function onRawEvent(event) { if ((event.name == "openwindow" || event.name == "activewindowv2" && event.data != "") && opening.running) { opening.stop(); if (root.line?.phase == "busy") root.leave() } }
    }

    // LOW BATTERY AND TIMERS

    property var batteryLine: null

    Connections {
        target: Battery
        enabled: Battery.available
        // Later, when the time left is new too
        function onLowChanged() { Qt.callLater(root.battery) }
        function onCriticalChanged() { Qt.callLater(root.battery) }
    }

    function battery() {
        if (batteryLine) { const old = batteryLine; batteryLine = null; forget(old) }
        if (!Battery.low) return
        const left = Battery.timeLeft > 0 ? `About ${Battery.longDuration(Battery.timeLeft)} left.` : Battery.level + "% left."
        batteryLine = send({ app: "Battery", glyph: "battery-1", title: "Battery", body: left, insists: true, red: Battery.critical,
            button: Settings.powerSaver ? null : { text: "Save power", done: "Saving power", run: () => Power.setProfile("quiet") } })
        Sounds.play("low-battery")
    }

    Connections {
        target: Timers
        function onEnded(name, alarm) {
            const entry = root.send({ app: "Timer", glyph: alarm ? "clock-alarm" : "hourglass", title: alarm ? "Alarm" : name || "Timer", body: alarm ? `It's ${name}.` : "Time is up.", insists: true, urgent: true,
                button: { text: "Stop", run: () => Timers.stopRinging() } })
            // In the time panel, where there's room for it
            entry.actions = [{ text: "5 more minutes", run: () => { Timers.stopRinging(); Timers.start(5, name); root.dismiss(entry) } }]
        }
    }
}
