import QtQuick

import qs.components
import qs.config
import qs.services

MenuPage {
    id: root

    Column {
        width: parent.width
        spacing: Settings.space2
        Row {
            spacing: Settings.space3
            Button { glyph: Audio.icon; tip: Audio.isMuted ? "Unmute" : "Mute"; onClicked: Audio.toggleMute() }
            StyledText { anchors.verticalCenter: parent.verticalCenter; kind: "action"; text: Audio.isMuted ? "Muted" : Audio.level + "%" }
        }
        Ruler { focus: true; width: parent.width; value: Audio.level; normal: 50; onMoved: value => Audio.setLevel(value); Accessible.name: "Volume" }
    }

    // Rows reach past the text, 4 px from the panel's edge
    Column {
        x: -Settings.space3
        width: parent.width + Settings.space3 * 2
        visible: Audio.outputs.length > 0
        Repeater {
            model: Audio.outputs
            ListRow {
                required property var modelData
                width: parent.width
                text: Audio.nodeName(modelData)
                on: Audio.isDefault(modelData)
                tip: truncated ? text : ""
                readonly property bool truncated: implicitContentWidth > width
                onClicked: Audio.setDefault(modelData)
            }
        }
    }

    Button { width: parent.width; text: "Sound settings"; onClicked: { Panels.close(); Shortcuts.triggered("audio") } }
}
