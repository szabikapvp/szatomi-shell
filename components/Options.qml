import QtQuick
import QtQuick.Templates as T

import qs.config
import qs.utils

// One of 2 to 4 short options: a black box on a gray track. Tab stops once, the arrows move the choice
T.Control {
    id: root

    // Each { value, text }
    property var options: []
    property var current
    property var tone: Colors.plain
    readonly property real radius: Settings.radiusMd
    readonly property int gap: Settings.px(3)
    readonly property int index: options.findIndex(option => option.value === current)
    readonly property Item chosen: index >= 0 && items.count > index ? items.itemAt(index) : null

    signal picked(var value)

    focusPolicy: Qt.StrongFocus
    implicitWidth: row.implicitWidth + gap * 2
    implicitHeight: Settings.control

    Keys.onLeftPressed: move(-1)
    Keys.onRightPressed: move(1)

    function move(by) {
        const next = Math.max(0, Math.min(options.length - 1, index + by))
        if (next != index) picked(options[next].value)
    }

    background: Rectangle {
        radius: root.radius
        color: root.tone.control

        Rectangle {
            visible: root.chosen != null
            x: root.gap + (root.chosen?.x ?? 0)
            y: root.gap
            width: root.chosen?.width ?? 0
            height: parent.height - root.gap * 2
            radius: Settings.inner(root.radius, root.gap, Settings.radiusSm)
            color: root.enabled ? root.tone.selected : root.tone.controlOff
            Behavior on x { Anim {} }
            Behavior on width { Anim {} }
        }
    }

    Row {
        id: row
        x: root.gap
        y: root.gap

        Repeater {
            id: items
            model: root.options

            Item {
                id: option
                required property var modelData
                required property int index
                readonly property bool on: index == root.index

                implicitWidth: word.implicitWidth + Settings.px(9) * 2
                width: implicitWidth
                height: root.height - root.gap * 2

                StyledText {
                    id: word
                    anchors.centerIn: parent
                    kind: "action"
                    text: option.modelData.text
                    color: !root.enabled ? root.tone.faint : option.on ? root.tone.textOnSelected : area.containsMouse ? root.tone.text : root.tone.muted
                    Behavior on color { ColorAnim {} }
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: root.enabled && !option.on ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: if (!option.on) root.picked(option.modelData.value)
                }
            }
        }
    }

    FocusRing { targetRadius: root.radius }
}
