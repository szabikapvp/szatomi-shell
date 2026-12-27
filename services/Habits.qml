pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// What is used at which hour, so the launcher can offer it before you type. Only stored on this computer, and only
// how often: { "app:id": [24 counts], "project:path": …, "device:address": … }
Singleton {
    id: root

    property alias counts: saved.counts
    property alias last: saved.last

    FileView {
        id: file
        path: Quickshell.statePath("habits.json")
        blockLoading: true
        printErrors: false
        onAdapterUpdated: Qt.callLater(file.writeAdapter)
        adapter: JsonAdapter { id: saved; property var counts: ({}); property var last: ({}) }
    }
    Component.onCompleted: file.text()

    function note(key) {
        if (!Settings.launcherSuggestions) return
        const next = Object.assign({}, counts)
        const hours = next[key] ? Array.from(next[key]) : Array(24).fill(0)
        // Old habits fade, or something used for a month last year would stay forever
        hours[new Date().getHours()] = Math.min(20, hours[new Date().getHours()] * 0.95 + 1)
        next[key] = hours
        counts = next
        const times = Object.assign({}, last)
        times[key] = Date.now()
        last = times
    }

    // How much it belongs to this hour, the ones beside it count half
    function now(key) {
        const hours = counts[key]
        const hour = new Date().getHours()
        return hours ? hours[hour] + (hours[(hour + 1) % 24] + hours[(hour + 23) % 24]) / 2 : 0
    }

    function clear() { counts = ({}); last = ({}) }
}
