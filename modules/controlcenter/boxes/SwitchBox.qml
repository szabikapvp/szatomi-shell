import QtQuick

import qs.components
import qs.config
import qs.utils

// A switch: an icon and a word. With a page behind it, the icon sits in a gray square and switches, and the rest opens
// the page. Alone in one cell there is no rest, so a click switches and a right click opens the page
Box {
    id: root

    property string glyph: ""
    property string name: ""
    property string detail: ""
    property string page: ""
    // Something red that runs right now
    property bool live: false
    default property alias extra: corner.data
    readonly property bool split: page != "" && w > 1

    signal switched()

    tip: w == 1 ? (detail != "" && detail != name ? `${name}, ${detail}` : name) : ""
    Accessible.role: Accessible.CheckBox
    Accessible.checked: on
    onClicked: split ? pageRequested(page) : switched()
    onRightClicked: if (page != "") pageRequested(page)

    contentItem: Item {
        Icon {
            visible: root.w == 1
            anchors.centerIn: parent
            name: root.glyph
            size: Settings.iconSizeAlone
            filled: root.on
            color: root.ground.text
        }

        Pressable {
            id: button
            visible: root.w > 1
            enabled: root.split
            x: Settings.space3
            y: Settings.space3
            width: Settings.cell - Settings.space3 * 2
            height: width
            tone: root.ground
            tip: root.split ? (root.on ? "Turn off" : "Turn on") : ""
            onClicked: root.switched()
            background: Rectangle {
                visible: root.split
                radius: Settings.radiusMd
                color: button.lit ? root.ground.controlHover : root.ground.control
                Behavior on color { ColorAnim {} }
            }
            contentItem: Item { Icon { anchors.centerIn: parent; name: root.glyph; size: Settings.iconSizeAlone; filled: root.on; color: root.ground.text } }
        }

        Column {
            visible: root.w > 1
            x: root.h > 1 ? Settings.space3 : button.x + button.width + Settings.space3
            y: root.h > 1 ? parent.height - height - Settings.space3 : (parent.height - height) / 2
            width: parent.width - x - Settings.space3
            // A long name takes the line of the state, which the color says too
            StyledText { id: title; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; kind: "action"; tone: root.ground; text: root.name }
            StyledText { visible: text != "" && title.lineCount < 2; width: parent.width; elide: Text.ElideRight; quiet: true; tone: root.ground; text: root.detail }
        }

        Item {
            id: corner
            visible: root.w > 1 && root.h > 1
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.rightMargin: Settings.space3
            anchors.topMargin: Settings.space3
            width: childrenRect.width
            height: Settings.px(48)
        }

        Mark { visible: root.live; x: parent.width - width - Settings.space3; y: Settings.space3; kind: "red"; live: true }
    }
}
