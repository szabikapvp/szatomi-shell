import QtQuick
import Quickshell.Io

import qs.components
import qs.config
import qs.services

// Above the clock: the time, what you missed, the month, a timer and a stopwatch, and how long the computer has been on
MenuPage {
    id: root

    property int most: 1000
    readonly property var apps: {
        const names = []
        for (const entry of Notifications.all) if (!names.includes(entry.app)) names.push(entry.app)
        return names
    }
    property bool setting: false

    Component.onCompleted: uptime.running = true
    Process {
        id: uptime
        command: ["cat", "/proc/uptime"]
        property string text: ""
        stdout: SplitParser {
            onRead: line => {
                const minutes = Math.floor(parseFloat(line) / 60)
                uptime.text = minutes < 60 ? minutes + " min" : Math.floor(minutes / 60) + " h " + minutes % 60 + " min"
            }
        }
    }

    Column {
        id: head
        StyledText { kind: "num"; text: Clock.time }
        StyledText { quiet: true; text: Clock.date }
    }

    Column {
        visible: Notifications.unseen
        width: parent.width
        spacing: Settings.space4

        Scroller {
            width: parent.width
            // What the rest of the panel leaves, so the month never leaves the screen
            height: Math.min(contentHeight, Math.max(Settings.px(120), root.most - head.height - rest.height - clear.height - Settings.space4 * 7))
            contentHeight: groups.height
            Column {
                id: groups
                width: parent.width
                spacing: Settings.space4
                Repeater {
                    model: root.apps
                    Column {
                        id: group
                        required property string modelData
                        readonly property var entries: Notifications.all.filter(entry => entry.app == modelData)
                        width: groups.width
                        spacing: Settings.space3
                        StyledText { visible: root.apps.length > 1 || group.entries.length > 1; kind: "label"; quiet: true; text: group.modelData }
                        Repeater { model: group.entries; NotificationItem { required property var modelData; entry: modelData; width: group.width } }
                    }
                }
            }
        }
        Button { id: clear; visible: Notifications.all.length > 1; text: "Clear all"; onClicked: Notifications.clear() }
        Divider { width: parent.width }
    }

    Column {
        id: rest
        width: parent.width
        spacing: Settings.space4

        Month { width: parent.width }

        Row {
            width: parent.width
            spacing: Settings.space2
            visible: !root.setting
            Button {
                width: (parent.width - Settings.space2) / 2
                focus: true
                glyph: "timer"
                still: true
                text: Timers.running ? Timers.text(Timers.left) : "Timer"
                onClicked: Timers.running ? Timers.cancel() : root.setting = true
            }
            Button {
                width: (parent.width - Settings.space2) / 2
                still: true
                text: Timers.counting ? Timers.text(Timers.passed) : "Stopwatch"
                onClicked: Timers.started > 0 ? Timers.toggleStopwatch() : Timers.counting ? Timers.clearStopwatch() : Timers.toggleStopwatch()
            }
        }

        Row {
            visible: root.setting
            spacing: Settings.space2
            NumberField { id: minutes; width: Settings.px(110); from: 1; to: 1440; value: 5; unit: "min"; onMoved: next => value = next }
            Button { kind: "main"; text: "Start"; onClicked: { Timers.start(minutes.value); root.setting = false } }
            Button { text: "Cancel"; onClicked: root.setting = false }
        }

        StyledText { kind: "label"; quiet: true; text: "On for " + uptime.text }
    }
}
