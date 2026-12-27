import QtQuick
import QtQuick.Layouts
import "../../components"
import "../../components/widgets"

import qs.old.config
import qs.old.utils

// A song or a playlist in the music library: its cover, name and a line about it. The one playing is in the accent
Rectangle {
    id: root

    property string cover
    // Stands in for a missing cover
    property string icon: "music"
    property string text
    property string subtext
    // Dim text on the right, like a song's length
    property string detail
    // Picked, like the playlist that's shown
    property bool selected: false
    // Playing right now
    property bool current: false
    // The keyboard is on it, set by the list that holds the keyboard
    property bool focused: false

    signal clicked()

    readonly property int inset: Settings.spacing / 2

    implicitHeight: Settings.musicCoverThumbSize + inset * 2
    radius: Settings.radiusSm
    color: Qt.alpha(Colors.foreground, mouseArea.pressed ? 0.2 : root.selected || mouseArea.containsMouse ? 0.1 : 0)

    Behavior on color { ColorAnim {} }

    // Inside the row, since the list cuts off anything outside it. Not the accent, which marks what's playing
    FocusRing {
        shown: root.focused
        anchors.margins: 0
        radius: root.radius
        border.color: Colors.foreground
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onClicked: root.clicked()
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: root.inset
        anchors.rightMargin: Settings.spacing
        spacing: Settings.spacing

        AlbumCover {
            source: root.cover
            icon: root.icon
            radius: Math.max(0, root.radius - root.inset)
            Layout.preferredWidth: Settings.musicCoverThumbSize
            Layout.preferredHeight: Settings.musicCoverThumbSize
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                text: root.text
                color: root.current ? Colors.primary : Colors.text
                font.pixelSize: Settings.fontSize
                font.family: Settings.fontFamily
                font.bold: root.current || root.selected
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            StyledText {
                visible: text != ""
                text: root.subtext
                color: Qt.alpha(Colors.text, 0.6)
                font.pixelSize: Settings.fontSize - Settings.px(4)
                font.family: Settings.fontFamily
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }

        Icon {
            visible: root.current
            icon: "playing"
            size: Settings.buttonIconSize
            color: Colors.primary
        }

        StyledText {
            visible: text != ""
            text: root.detail
            color: Qt.alpha(Colors.text, 0.6)
            font.pixelSize: Settings.fontSize - Settings.px(2)
            font.family: Settings.fontFamily
        }
    }
}
