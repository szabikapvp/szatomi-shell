import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

import qs.components
import qs.config
import qs.services

// The pointer becomes a circle of enlarged pixels. A click copies the color of the middle one, the arrows go by a pixel
PanelWindow {
    id: root

    required property var modelData
    readonly property string display: modelData.name
    readonly property bool main: display == Capture.display
    readonly property int across: 9
    readonly property int cell: Settings.px(16)
    property point pointer: Qt.point(width / 2, height / 2)
    readonly property real ratio: source.w > 0 ? source.w / width : 1
    readonly property int column: Math.floor(pointer.x * ratio)
    readonly property int line: Math.floor(pointer.y * ratio)
    readonly property var source: (file.loaded ? Capture.pixels(file.data()) : null) ?? { w: 0, h: 0, at: () => "#000000" }
    readonly property string color_: source.at(column, line)

    screen: modelData
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    FileView { id: file; path: Capture.picture(root.display); blockLoading: true }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            const step = (event.modifiers & Qt.ShiftModifier ? 10 : 1) / root.ratio
            const way = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[event.key]
            if (event.key == Qt.Key_Escape) Capture.cancel()
            else if (event.key == Qt.Key_Return || event.key == Qt.Key_Enter) Capture.pick(root.color_)
            else if (way) root.pointer = Qt.point(Math.max(0, Math.min(root.width - 1, root.pointer.x + way[0] * step)), Math.max(0, Math.min(root.height - 1, root.pointer.y + way[1] * step)))
            else return
            event.accepted = true
        }

        Image { id: still; anchors.fill: parent; cache: false; source: `file://${Capture.picture(root.display)}?${Capture.stamp}` }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.BlankCursor
            onPositionChanged: mouse => { Capture.display = root.display; root.pointer = Qt.point(mouse.x, mouse.y) }
            onClicked: mouse => { if (mouse.button == Qt.RightButton) Capture.cancel(); else Capture.pick(root.color_) }
        }

        Rectangle {
            id: ring
            visible: root.main
            x: root.pointer.x - width / 2
            y: root.pointer.y - height / 2
            width: glass.width + Settings.ring * 2
            height: width
            radius: width / 2
            color: Colors.bg

            ClippingRectangle {
                id: glass
                anchors.centerIn: parent
                width: root.across * root.cell
                height: width
                radius: width / 2
                color: Colors.bg
                Image {
                    readonly property int half: (root.across - 1) / 2
                    x: (half - root.column) * root.cell
                    y: (half - root.line) * root.cell
                    width: root.source.w * root.cell
                    height: root.source.h * root.cell
                    cache: false
                    smooth: false
                    source: still.source
                }
                // White and black, so it can be seen on every color
                Rectangle { anchors.centerIn: parent; width: root.cell + Settings.hairline * 2; height: width; color: "transparent"; border.width: Settings.hairline; border.color: Colors.contrast(root.color_, Colors.veil.text) > 2 ? Colors.veil.text : Colors.of(true).bg }
            }
        }

        Rectangle {
            visible: root.main
            readonly property int below: ring.y + ring.height + Settings.space4 - Settings.ring
            x: Math.max(Settings.space2, Math.min(parent.width - width - Settings.space2, root.pointer.x - width / 2))
            y: below + height <= parent.height ? below : ring.y - height - Settings.space4 + Settings.ring
            width: code.width + Settings.space3 * 2
            height: Settings.control + Settings.space1
            radius: Settings.radiusFloat
            color: Colors.floating.fill
            Row {
                id: code
                anchors.centerIn: parent
                spacing: Settings.space2
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: Settings.px(16); height: width; radius: Settings.radiusSm; color: root.color_ }
                StyledText { tone: Colors.floating; text: root.color_ }
            }
        }
    }
}
