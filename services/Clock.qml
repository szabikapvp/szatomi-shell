pragma Singleton

import QtQuick
import Quickshell

import qs.config

// The time, once for the whole shell. Counts seconds only while something shows them
Singleton {
    id: root

    property int watchers: 0
    readonly property date now: clock.date
    readonly property string time: Qt.locale("en_US").toString(now, Settings.timeFormat)
    readonly property string date: Qt.locale("en_US").toString(now, Settings.dateFormat)
    // With the day in three letters, for the bar
    readonly property string dateShort: Qt.locale("en_US").toString(now, Settings.dateFormat.replace("dddd", "ddd"))

    SystemClock { id: clock; precision: root.watchers > 0 ? SystemClock.Seconds : SystemClock.Minutes }

    // When something happened: just now, 5 min ago, 3 h ago, then its date in numbers. A date, or its milliseconds
    function ago(time) {
        const when = new Date(time)
        const minutes = Math.floor((now - when) / 60000)
        if (minutes < 1) return "just now"
        if (minutes < 60) return minutes + " min ago"
        if (when.toDateString() == now.toDateString()) return Math.floor(minutes / 60) + " h ago"
        return Qt.formatDate(when, when.getFullYear() == now.getFullYear() ? "dd/MM" : "dd/MM/yyyy")
    }
}
