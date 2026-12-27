import Quickshell
import QtQuick
import QtQuick.Layouts
import Quickshell.Wayland
import "../../components"
import "../../components/widgets"

import qs.old.config
import qs.services
import qs.old.utils

// Covers its display while a point is picked on screen for the autoclicker. Clicking sets it, Escape cancels
PanelWindow {
    id: root

    property var modelData
    screen: modelData

    readonly property bool shown: AutoClicker.picking

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    visible: shown || content.opacity > 0

    Item {
        id: content

        anchors.fill: parent
        focus: true
        opacity: root.shown ? 1 : 0

        Behavior on opacity { Fade {} }

        Keys.onEscapePressed: AutoClicker.cancelPick()

        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(Colors.background, 0.3)
        }

        // Lines through the pointer, so the spot can be lined up with what's on screen
        Rectangle {
            visible: area.containsMouse
            x: 0
            y: Math.round(area.mouseY)
            width: parent.width
            height: 1
            color: Colors.primary
        }

        Rectangle {
            visible: area.containsMouse
            x: Math.round(area.mouseX)
            y: 0
            width: 1
            height: parent.height
            color: Colors.primary
        }

        Rectangle {
            id: hint

            anchors.horizontalCenter: parent.horizontalCenter
            y: Settings.windowSpacing * 4
            implicitWidth: hintRow.implicitWidth + Settings.spacing * 4
            implicitHeight: hintRow.implicitHeight + Settings.spacing * 2
            radius: height / 2
            color: Colors.background
            border.width: 1
            border.color: Colors.backgroundSubtle

            RowLayout {
                id: hintRow

                anchors.centerIn: parent
                spacing: Settings.spacing

                Icon {
                    icon: "crosshair"
                    size: Settings.buttonIconSize
                    color: Colors.primary
                }

                StyledText {
                    text: "Click where the clicks should land"
                    color: Colors.text
                    font.pixelSize: Settings.fontSize
                    font.family: Settings.fontFamily
                    font.bold: true
                }

                KeyCaps { combo: "ESCAPE" }

                StyledText {
                    text: "to cancel"
                    color: Qt.alpha(Colors.text, 0.6)
                    font.pixelSize: Settings.fontSize - Settings.px(2)
                    font.family: Settings.fontFamily
                }
            }
        }

        MouseArea {
            id: area

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.CrossCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton

            // Right click cancels too, for when the keyboard is elsewhere
            onClicked: (mouse) => {
                if (mouse.button == Qt.RightButton) AutoClicker.cancelPick()
                else AutoClicker.finishPick(root.screen, mouse.x / width, mouse.y / height)
            }
        }
    }
}
