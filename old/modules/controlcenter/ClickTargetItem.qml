import QtQuick
import QtQuick.Layouts
import "../../components"
import "../../components/widgets"

import qs.old.config
import qs.old.utils

// Something the autoclicker can click, an app's window or the screen. The picked one is marked like a dropdown's
Rectangle {
    id: root

    property string text
    property string subtext
    // An app's icon from the theme, or one of the shell's own when there's none
    property string image
    property string icon
    property bool selected: false
    // Picked, but not there to click right now
    property bool missing: false

    signal clicked()

    // Tab reaches it, Enter or Space picks it
    activeFocusOnTab: true
    Keys.onPressed: (event) => {
        if (event.key != Qt.Key_Return && event.key != Qt.Key_Enter && event.key != Qt.Key_Space) return
        root.clicked()
        event.accepted = true
    }

    FocusRing {}

    Layout.fillWidth: true
    implicitHeight: row.implicitHeight + Settings.spacing * 1.5

    radius: Settings.radiusSm
    color: Qt.alpha(Colors.foreground, mouseArea.pressed ? 0.2 : mouseArea.containsMouse ? 0.1 : 0)

    Behavior on color { ColorAnim {} }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onClicked: root.clicked()
    }

    RowLayout {
        id: row

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Settings.spacing
        anchors.verticalCenter: parent.verticalCenter

        spacing: Settings.spacing

        Image {
            visible: root.image != ""
            source: root.image
            sourceSize.width: Settings.buttonIconSize
            sourceSize.height: Settings.buttonIconSize
            Layout.preferredWidth: Settings.buttonIconSize
            Layout.preferredHeight: Settings.buttonIconSize
            fillMode: Image.PreserveAspectFit
            opacity: root.missing ? 0.5 : 1
        }

        Icon {
            visible: root.image == ""
            icon: root.icon
            size: Settings.buttonIconSize
            color: root.missing ? Qt.alpha(Colors.text, 0.5) : Colors.text
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                text: root.text
                color: root.selected ? Colors.primary : Colors.text
                font.pixelSize: Settings.fontSize
                font.family: Settings.fontFamily
                font.bold: root.selected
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
            visible: root.selected
            icon: "check"
            size: Settings.buttonIconSize
            color: Colors.primary
        }
    }
}
