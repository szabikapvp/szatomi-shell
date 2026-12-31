import QtQuick

import qs.components
import qs.config
import qs.services

MenuPage {
    id: root

    // The mixer takes the place of the rest
    property bool mixing: false
    // As wide as its blocks. Five of them are as wide as the rest of the panel
    readonly property int block: Math.floor((usual - Settings.space4 * 2 - Settings.space3 * 4) / 5)
    wide: mixing ? mixer.columns * (block + Settings.space3) - Settings.space3 + Settings.space4 * 2 : usual
    onMixingChanged: {
        if (mixing) Audio.refreshClients()
        const next = mixing ? back : more
        next.forceActiveFocus()
    }

    Column {
        visible: !root.mixing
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
        visible: !root.mixing && Audio.outputs.length > 0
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

    Row {
        visible: !root.mixing
        width: parent.width
        spacing: Settings.space2
        Button { id: more; width: (parent.width - Settings.space2) / 2; text: "Mixer"; onClicked: root.mixing = true }
        Button { width: more.width; text: "Sound settings"; onClicked: { Panels.close(); Shortcuts.triggered("audio") } }
    }

    // THE MIXER

    Row {
        visible: root.mixing
        spacing: Settings.space3
        Button { id: back; glyph: "arrow-left"; tip: "Back"; onClicked: root.mixing = false }
        StyledText { anchors.verticalCenter: parent.verticalCenter; kind: "h3"; text: "Mixer" }
    }

    // At most five in a row and the rows about as long, only with their icons. A middle click mutes, like on the bar
    Grid {
        id: mixer
        visible: root.mixing
        columns: Math.ceil(Audio.mixer.length / Math.ceil(Audio.mixer.length / 5))
        spacing: Settings.space3
        Repeater {
            model: root.mixing ? Audio.mixer : []
            Block {
                id: block
                required property var modelData
                readonly property bool muted: modelData.muted()
                width: root.block
                standing: true
                glyph: modelData.glyph
                image: modelData.image
                value: muted ? 0 : modelData.volume()
                words: muted ? "Muted" : Math.round(value * 100) + "%"
                Accessible.name: modelData.name
                onMoved: value => { if (muted) modelData.setMuted(false); modelData.setVolume(value) }
                onDoubleClicked: moved(1)
                TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: block.modelData.setMuted(!block.muted) }
                Tooltip { text: block.modelData.name; target: block; wanted: hover.hovered }
                HoverHandler { id: hover }
            }
        }
    }
}
