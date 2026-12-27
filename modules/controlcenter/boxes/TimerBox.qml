import QtQuick

import qs.components
import qs.config
import qs.services

Box {
    id: root
    round: h > 1
    onClicked: { Shortcuts.triggered("timer"); done() }
    contentItem: Item {
        Dial {
            visible: root.h > 1
            anchors.fill: parent
            anchors.margins: Settings.px(13)
            value: Timers.running && Timers.length > 0 ? 1 - Timers.left / Timers.length : 0
            number: Timers.running ? Timers.text(Timers.left) : "0:00"
            word: Timers.running ? Timers.label || "of " + Timers.lengthText(Timers.length / 60000) : "Timer"
        }
        DotRow {
            visible: root.lengthy
            x: root.aside
            anchors.verticalCenter: parent.verticalCenter
            count: Math.max(1, Math.floor((parent.width - x - Settings.space3 + spacing) / (Settings.dot(dot) + spacing)))
            value: Timers.running && Timers.length > 0 ? Timers.left / Timers.length : 0
        }
        Column {
            visible: root.h == 1
            x: Settings.space3
            anchors.verticalCenter: parent.verticalCenter
            StyledText { kind: "h2"; text: Timers.running ? Timers.text(Timers.left) : "0:00" }
            StyledText { quiet: true; text: Timers.label || "Timer" }
        }
    }
}
