pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// The timer, the alarms and the stopwatch. They run on the clock, not by counting, so a sleeping computer or a restarted shell
// doesn't lose time
Singleton {
    id: root

    property alias ends: saved.ends
    property alias length: saved.length
    property alias paused: saved.paused
    property alias started: saved.started
    property alias stopped: saved.stopped
    property alias label: saved.label
    readonly property var recent: saved.recent
    // How long each round of the stopwatch took, the newest first
    readonly property var rounds: saved.rounds
    readonly property real round: passed - Array.from(rounds).reduce((sum, one) => sum + one, 0)
    // As { id, hours, minutes, next }, where next is when it rings, or 0 while it's off
    readonly property var alarms: saved.alarms
    // Something shows tenths
    property bool fine: false

    property real now: Date.now()
    readonly property bool running: ends > 0 || paused > 0
    readonly property real left: paused > 0 ? paused : Math.max(0, ends - now)
    readonly property bool counting: started > 0 || stopped > 0
    readonly property real passed: started > 0 ? now - started : stopped
    property bool ringing: false

    // What ended: the timer's name, or an alarm's time
    signal ended(string name, bool alarm)

    FileView {
        id: file
        path: Quickshell.statePath("timer.json")
        blockLoading: true
        printErrors: false
        onAdapterUpdated: Qt.callLater(file.writeAdapter)
        adapter: JsonAdapter {
            id: saved
            // When it ends, how long it was, and what was left when it was paused, in ms
            property real ends: 0
            property real length: 0
            property real paused: 0
            property string label: ""
            // When the stopwatch started, or how far it was when it stopped
            property real started: 0
            property real stopped: 0
            property var rounds: []
            property var recent: [10, 25, 60]
            property var alarms: []
        }
    }
    Component.onCompleted: file.text()

    Timer {
        interval: root.fine && root.started > 0 ? 100 : 200
        repeat: true
        running: root.ends > 0 || root.started > 0 || Array.from(root.alarms).some(alarm => alarm.next > 0)
        triggeredOnStart: true
        onTriggered: {
            root.now = Date.now()
            if (root.ends > 0 && root.now >= root.ends) root.finish()
            for (const alarm of Array.from(root.alarms)) if (alarm.next > 0 && root.now >= alarm.next) root.sound(alarm)
        }
    }

    function start(minutes, name) {
        length = minutes * 60000
        saved.recent = [minutes].concat(Array.from(saved.recent).filter(one => one != minutes)).slice(0, 3)
        label = name ?? ""
        paused = 0
        now = Date.now()
        ends = now + length
    }

    function pause() {
        if (paused > 0) {
            now = Date.now()
            ends = now + paused
            paused = 0
        } else {
            paused = Math.max(1, ends - Date.now())
            ends = 0
        }
    }

    function cancel() { ends = 0; paused = 0; label = "" }

    function finish() {
        const late = now - ends
        ends = 0
        paused = 0
        ended(label, false)
        // One that ended while the computer slept is only shown
        if (late < 60000) ring()
    }

    // Four strikes, a pause, again, until it's stopped or 30 seconds pass
    function ring() {
        ringing = true
        Sounds.play("timer")
        silence.restart()
    }

    function stopRinging() { ringing = false; Sounds.stop() }

    Timer { interval: 1610; repeat: true; running: root.ringing; onTriggered: Sounds.play("timer") }
    Timer { id: silence; interval: 30000; onTriggered: root.stopRinging() }

    function toggleStopwatch() {
        now = Date.now()
        if (started > 0) { stopped = now - started; started = 0 }
        else { started = now - stopped; stopped = 0 }
    }

    function clearStopwatch() { started = 0; stopped = 0; saved.rounds = [] }
    function nextRound() { now = Date.now(); saved.rounds = [round].concat(Array.from(saved.rounds)) }

    // ALARMS

    // The next time it is that late
    function nextAt(hours, minutes) {
        const at = new Date()
        at.setHours(hours, minutes, 0, 0)
        if (at.getTime() <= Date.now()) at.setDate(at.getDate() + 1)
        return at.getTime()
    }
    function addAlarm(hours, minutes) {
        const same = Array.from(saved.alarms).filter(one => one.hours != hours || one.minutes != minutes)
        saved.alarms = same.concat([{ id: Date.now().toString(36), hours: hours, minutes: minutes, next: nextAt(hours, minutes) }]).sort((a, b) => a.hours * 60 + a.minutes - b.hours * 60 - b.minutes)
    }
    function setAlarm(id, on) { saved.alarms = Array.from(saved.alarms).map(one => one.id == id ? Object.assign({}, one, { next: on ? nextAt(one.hours, one.minutes) : 0 }) : one) }
    function removeAlarm(id) { saved.alarms = Array.from(saved.alarms).filter(one => one.id != id) }
    function clockText(alarm) { return Qt.locale("en_US").toString(new Date(2000, 0, 1, alarm.hours, alarm.minutes), Settings.timeFormat) }

    // It rings once and is off again
    function sound(alarm) {
        const late = now - alarm.next
        setAlarm(alarm.id, false)
        ended(clockText(alarm), true)
        if (late < 60000) ring()
    }

    // 10 min, 1 h, 1 h 30 min, 45 s
    function lengthText(minutes) {
        if (minutes < 1) return Math.round(minutes * 60) + " s"
        const hours = Math.floor(minutes / 60), rest = Math.round(minutes % 60 * 10) / 10
        return [hours > 0 ? hours + " h" : "", rest > 0 ? rest + " min" : ""].filter(part => part).join(" ")
    }
    // 1:23.4
    function tenths(ms) { return text(Math.floor(ms / 1000) * 1000) + "." + Math.floor(ms % 1000 / 100) }

    // 18:40, and 1:18:40 from an hour up
    function text(ms) {
        const all = Math.max(0, Math.ceil(ms / 1000))
        const two = value => String(value).padStart(2, "0")
        const hours = Math.floor(all / 3600)
        return (hours > 0 ? hours + ":" + two(Math.floor(all % 3600 / 60)) : Math.floor(all / 60)) + ":" + two(all % 60)
    }
}
