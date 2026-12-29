import QtQuick

import qs.config
import qs.utils

// One row of a list in a panel: an icon, a name, what explains it, and something at its end. Black when it's chosen. It
// reaches 12 px past the text on both sides
Pressable {
    id: root

    property string glyph: ""
    property string detail: ""
    property string side: ""
    // How large the name is
    property string kind: "bodySm"
    property bool on: false
    property bool danger: false
    // Marked with the keyboard, which stays in the list
    property bool highlighted: false
    // Its highlight is closer to the edge of a box than text is
    readonly property int spare: Settings.space4 - Settings.space1
    readonly property bool shines: lit || highlighted && enabled
    // Something else than an icon in front
    property alias lead: front.data
    default property alias end: trail.data
    readonly property color ink: !enabled ? tone.faint : on ? tone.textOnSelected : danger ? tone.errorText : tone.text

    radius: Settings.radiusRow
    implicitHeight: detail != "" ? Settings.rowTall : Settings.row
    implicitWidth: Settings.px(200)
    leftPadding: Settings.padding
    rightPadding: Settings.padding
    Accessible.role: Accessible.ListItem

    background: Rectangle {
        radius: root.radius
        color: root.on ? (root.shines ? root.tone.selectedHover : root.tone.selected) : root.shines ? root.tone.hover : Qt.alpha(root.tone.hover, 0)
        Behavior on color { ColorAnim {} }
    }

    contentItem: Item {
        Icon { id: icon; visible: root.glyph != ""; x: root.text == "" ? (parent.width - width) / 2 : 0; anchors.verticalCenter: parent.verticalCenter; name: root.glyph; filled: root.on; color: root.ink }
        Row { id: front; anchors.verticalCenter: parent.verticalCenter }
        Column {
            x: icon.visible ? icon.width + Settings.space2 : front.width > 0 ? front.width + Settings.space3 : 0
            width: trail.x - x - (trail.width > 0 ? Settings.space2 : 0)
            anchors.verticalCenter: parent.verticalCenter
            StyledText { width: parent.width; elide: Text.ElideRight; kind: root.kind; text: root.text; color: root.ink }
            StyledText { visible: root.detail != ""; width: parent.width; elide: Text.ElideRight; kind: "label"; text: root.detail; color: root.on ? root.tone.mutedOnSelected : root.tone.muted }
        }
        Row {
            id: trail
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Settings.space2
            StyledText { visible: root.side != ""; anchors.verticalCenter: parent.verticalCenter; kind: "label"; text: root.side; color: root.on ? root.tone.mutedOnSelected : root.tone.muted }
        }
    }
}
