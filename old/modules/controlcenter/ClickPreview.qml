import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell.Wayland
import "../../components"
import "../../components/widgets"

import qs.old.config
import qs.old.utils

// Picture of what the autoclicker clicks, with a marker where the clicks land. Clicking or dragging on it moves the
// marker, arrow keys nudge it, Shift for bigger steps
Item {
    id: root

    // Captured live, a window even while it's on another workspace
    property var source: null
    // Shown instead when there's no source
    property string image
    // Shape of what's clicked, until the capture knows better
    property real aspect: 16 / 9
    // Where the clicks land, as fractions of the picture
    property real pointX: 0.5
    property real pointY: 0.5
    // Off when the clicks follow the pointer, which leaves nothing to aim
    property bool aiming: true
    // Shown over the picture while not aiming, or while there's nothing to show yet
    property string message
    property string messageIcon

    // Changes when what's captured is resized
    readonly property size captureSize: view.sourceSize

    signal picked(real x, real y)

    readonly property real radius: Settings.radiusSm

    activeFocusOnTab: aiming
    Keys.onPressed: (event) => {
        const step = event.modifiers & Qt.ShiftModifier ? 0.05 : 0.005
        const moves = { [Qt.Key_Left]: [-step, 0], [Qt.Key_Right]: [step, 0], [Qt.Key_Up]: [0, -step], [Qt.Key_Down]: [0, step] }
        const move = moves[event.key]
        if (!move) return
        root.picked(clamp(root.pointX + move[0]), clamp(root.pointY + move[1]))
        event.accepted = true
    }

    FocusRing {}

    ClippingRectangle {
        anchors.fill: parent
        radius: root.radius
        color: Colors.background

        // Sized to the picture's own shape, so fractions of it are fractions of what's clicked
        Item {
            id: frame

            readonly property real aspect: view.hasContent && view.sourceSize.height > 0 ? view.sourceSize.width / view.sourceSize.height : root.aspect

            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height * aspect)
            height: width / aspect

            Image {
                anchors.fill: parent
                visible: !root.source
                source: root.image ? "file://" + root.image : ""
                sourceSize.width: width
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: root.aiming ? 1 : 0.4

                Behavior on opacity { Fade {} }
            }

            ScreencopyView {
                id: view

                anchors.fill: parent
                visible: root.source !== null
                captureSource: root.source
                live: root.visible && root.source !== null
                opacity: root.aiming ? 1 : 0.4

                Behavior on opacity { Fade {} }
            }

            // Follows the pointer while dragging, the picked point otherwise
            Item {
                id: marker

                readonly property real shownX: area.pressed ? area.dragX : root.pointX
                readonly property real shownY: area.pressed ? area.dragY : root.pointY

                x: frame.width * shownX - width / 2
                y: frame.height * shownY - height / 2
                width: Settings.autoClickerMarkerSize
                height: width
                visible: root.aiming

                Behavior on x { enabled: !area.pressed; Anim {} }
                Behavior on y { enabled: !area.pressed; Anim {} }

                // Outlined in the background color, so it shows on any picture
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Qt.alpha(Colors.primary, 0.25)
                    border.width: Settings.px(3)
                    border.color: Colors.primary

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -1
                        radius: width / 2
                        color: "transparent"
                        border.width: 1
                        border.color: Colors.background
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: Settings.px(6)
                    height: width
                    radius: width / 2
                    color: Colors.primary
                    border.width: 1
                    border.color: Colors.background
                }
            }

            MouseArea {
                id: area

                property real dragX: 0
                property real dragY: 0

                anchors.fill: parent
                enabled: root.aiming
                cursorShape: Qt.CrossCursor
                // Keeps the control center from dragging the panel instead
                preventStealing: true

                onPressed: (mouse) => follow(mouse)
                onPositionChanged: (mouse) => follow(mouse)
                // Saved once let go, so a drag doesn't restart the clicking at every step
                onReleased: root.picked(dragX, dragY)

                function follow(mouse) {
                    dragX = root.clamp(mouse.x / width)
                    dragY = root.clamp(mouse.y / height)
                }
            }
        }

        // What's going on instead of aiming, or why there's no picture
        Rectangle {
            visible: root.message != ""
            anchors.centerIn: parent
            implicitWidth: messageRow.implicitWidth + Settings.spacing * 3
            implicitHeight: messageRow.implicitHeight + Settings.spacing * 1.5
            radius: height / 2
            color: Qt.alpha(Colors.background, 0.8)

            RowLayout {
                id: messageRow

                anchors.centerIn: parent
                spacing: Settings.spacing

                Icon {
                    visible: root.messageIcon != ""
                    icon: root.messageIcon
                    size: Settings.buttonIconSize
                    color: Colors.text
                }

                StyledText {
                    text: root.message
                    color: Colors.text
                    font.pixelSize: Settings.fontSize - Settings.px(2)
                    font.family: Settings.fontFamily
                    font.bold: true
                }
            }
        }
    }

    function clamp(value) {
        return Math.max(0, Math.min(1, value))
    }
}
