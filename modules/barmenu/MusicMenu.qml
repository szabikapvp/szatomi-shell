import QtQuick

import qs.components
import qs.config
import qs.services

MenuPage {
    id: root
    property real position: 0
    Timer { interval: 500; repeat: true; running: true; triggeredOnStart: true; onTriggered: root.position = Playing.position() }

    Row {
        width: parent.width
        spacing: Settings.space3
        Cover { id: cover; size: Settings.cell; source: Playing.cover }
        Column {
            width: parent.width - cover.width - Settings.space3
            anchors.verticalCenter: parent.verticalCenter
            StyledText { width: parent.width; elide: Text.ElideRight; kind: "action"; text: Playing.title || "Nothing is playing" }
            StyledText { width: parent.width; elide: Text.ElideRight; quiet: true; text: Playing.artist }
        }
    }

    Column {
        visible: Playing.length > 0
        width: parent.width
        spacing: Settings.space2
        DotRow { count: 28; value: Playing.length > 0 ? root.position / Playing.length : 0 }
        Item {
            width: parent.width
            height: now.height
            StyledText { id: now; kind: "label"; quiet: true; text: Timers.text(Math.floor(root.position) * 1000) }
            StyledText { anchors.right: parent.right; kind: "label"; quiet: true; text: Timers.text(Math.floor(Playing.length) * 1000) }
        }
    }

    Row {
        spacing: Settings.space2
        Button { glyph: "previous"; tip: "Back"; onClicked: Playing.previous() }
        Button { focus: true; kind: "main"; filled: true; glyph: Playing.playing ? "pause" : "play"; tip: Playing.playing ? "Pause" : "Play"; onClicked: Playing.toggle() }
        Button { glyph: "next"; tip: "Next"; onClicked: Playing.next() }
    }
}
