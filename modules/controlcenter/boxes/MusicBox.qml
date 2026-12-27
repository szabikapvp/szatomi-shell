import QtQuick

import qs.components
import qs.config
import qs.services
import "../../bar"

// Always black: the title, moving dots and buttons, from two rows of four cells on with the cover
Box {
    id: root
    on: true
    readonly property bool covered: w >= 4 && h > 1
    onClicked: { Shortcuts.triggered("music"); done() }

    component Tool: Pressable {
        id: tool
        property string glyph
        property int size: Settings.iconSize
        // Play is what the box is for, so it's in the opposite color
        property bool main: false
        tone: Colors.black
        width: Settings.control
        height: Settings.control
        background: Rectangle { radius: tool.radius; color: tool.main ? (tool.lit ? Colors.black.selectedHover : Colors.black.selected) : tool.lit ? Colors.black.controlHover : "transparent" }
        contentItem: Item { Icon { anchors.centerIn: parent; name: tool.glyph; filled: true; size: tool.size; color: tool.main ? Colors.black.textOnSelected : Colors.black.text } }
    }

    contentItem: Item {
        Cover { id: cover; visible: root.covered; x: Settings.space3; y: Settings.space3; size: parent.height - Settings.space3 * 2; source: Playing.cover; tone: Colors.black }

        Column {
            id: words
            x: root.covered ? cover.x + cover.size + Settings.space4 : Settings.space3
            y: root.h > 1 ? Settings.space3 : (parent.height - height) / 2
            width: (root.h > 1 ? parent.width : root.w > 4 ? parent.width * 0.4 : tools.x) - x - Settings.space3
            StyledText { width: parent.width; elide: Text.ElideRight; kind: "action"; tone: Colors.black; text: Playing.there ? Playing.title : "Nothing is playing" }
            StyledText { visible: text != ""; width: parent.width; elide: Text.ElideRight; quiet: true; tone: Colors.black; text: Playing.there ? Playing.artist : "" }
        }

        MusicDots {
            visible: root.h > 1 || root.w > 4
            x: root.h > 1 ? words.x : Math.round(parent.width * 0.4)
            y: Math.round(root.h > 1 ? (words.y + words.height + tools.y - height) / 2 : (parent.height - height) / 2)
            room: (root.h > 1 ? parent.width : tools.x) - x - Settings.space3
            rows: 9
            middle: true
            color: Colors.black.text
        }

        Row {
            id: tools
            spacing: Settings.space1
            x: root.h > 1 ? words.x - Settings.px(5) : parent.width - width - Settings.space2
            y: root.h > 1 ? parent.height - height - Settings.space2 : (parent.height - height) / 2
            Tool { visible: root.w > 2 || root.h > 1; glyph: "previous"; tip: "Back"; onClicked: Playing.previous() }
            Tool { main: true; glyph: Playing.playing ? "pause" : "play"; tip: Playing.playing ? "Pause" : "Play"; onClicked: Playing.toggle() }
            Tool { visible: root.w > 2 || root.h > 1; glyph: "next"; tip: "Next"; onClicked: Playing.next() }
        }
    }
}
