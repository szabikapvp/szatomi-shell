import QtQuick

import qs.config

// One row of a menu or a dropdown's list
Item {
    id: root

    property string glyph: ""
    property string text: ""
    property string side: ""
    property var keys: []
    property bool current: false
    // The one the pointer or the keyboard is on
    property bool marked: false
    property bool danger: false
    property bool usable: true
    readonly property var tone: Colors.floating
    readonly property color ink: !usable ? tone.faint : current ? tone.textOnSelected : danger ? tone.errorText : tone.text

    signal entered()
    signal clicked()

    implicitWidth: row.x + row.implicitWidth + (trail.visible ? Settings.space5 + trail.implicitWidth : 0) + Settings.padding
    implicitHeight: Settings.row

    Accessible.role: Accessible.MenuItem
    Accessible.name: text

    Rectangle {
        anchors.fill: parent
        radius: Settings.radiusMd
        color: root.current ? root.tone.selected : root.tone.hover
        visible: root.current || root.marked
    }

    Row {
        id: row
        x: root.glyph != "" ? Settings.space2 : Settings.padding
        anchors.verticalCenter: parent.verticalCenter
        spacing: Settings.space2
        Icon { visible: root.glyph != ""; anchors.verticalCenter: parent.verticalCenter; name: root.glyph; filled: root.current; color: root.ink }
        StyledText { anchors.verticalCenter: parent.verticalCenter; text: root.text; color: root.ink; width: Math.min(implicitWidth, root.width - row.x - x - Settings.padding); elide: Text.ElideRight }
    }

    Row {
        id: trail
        visible: root.side != "" || root.keys.length > 0
        anchors.right: parent.right
        anchors.rightMargin: Settings.padding
        anchors.verticalCenter: parent.verticalCenter
        StyledText { visible: root.side != ""; kind: "label"; text: root.side; color: root.current ? root.tone.mutedOnSelected : root.tone.muted }
        StyledText { visible: root.keys.length > 0; kind: "label"; text: root.keys.join(" "); color: root.current ? root.tone.mutedOnSelected : root.tone.muted }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.usable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onEntered: root.entered()
        onClicked: if (root.usable) root.clicked()
    }
}
