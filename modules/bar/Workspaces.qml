import QtQuick
import Quickshell.Hyprland

import qs.components
import qs.config
import qs.services
import qs.utils

// All workspaces from 1 to the last one that has windows or is active. Scrolling over them changes it
Item {
    id: root

    required property string display
    readonly property int current: Hyprland.monitors.values.find(monitor => monitor.name == display)?.activeWorkspace?.id ?? 1
    readonly property var used: Hyprland.workspaces.values.filter(space => space.id > 0 && space.toplevels.values.length > 0).map(space => space.id)
    readonly property int last: Math.max(1, current, ...used)

    function go(id) { Hyprland.dispatch(`hl.dsp.focus({ workspace = ${id} })`) }

    implicitWidth: row.width
    implicitHeight: Settings.control

    Row {
        id: row
        Repeater {
            model: root.last

            // The space around a square belongs to it, so it's easy to hit
            Pressable {
                id: space
                required property int index
                readonly property int number: index + 1
                readonly property bool on: number == root.current
                focusPolicy: Qt.NoFocus
                tip: "Workspace " + number
                width: square.width + Settings.px(6)
                height: Settings.control
                onClicked: root.go(number)
                Behavior on width { Anim {} }

                contentItem: Item {
                    Rectangle {
                        id: square
                        anchors.centerIn: parent
                        width: Settings.dot(space.on ? 22 : 8)
                        height: Settings.dot(8)
                        radius: Settings.radiusMark
                        color: Colors.text
                        opacity: space.on || root.used.includes(space.number) ? 1 : 0.14
                        Behavior on width { Anim {} }
                    }
                }
            }
        }
    }

    WheelHandler {
        property real rolled: 0
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            rolled += event.angleDelta.y
            const notches = Math.trunc(rolled / 120)
            rolled -= notches * 120
            if (notches) root.go(Math.max(1, root.current - notches))
        }
    }
}
