import QtQuick
import Quickshell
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

    // What each square should be: how wide from 0 to 1, whether it's there, and how strong. All of them move with one
    // value, so what one gives the other gets, and the spaces between them never change
    readonly property var goal: Array.from({ length: last }, (_, i) => [i + 1 == current ? 1 : 0, 1, i + 1 == current || used.includes(i + 1) ? 1 : 0.14])
    property var from: []
    property var to: []
    property real part: 1
    function look(i) {
        const a = from[i] ?? [0, 0, 0], b = to[i] ?? [0, 0, 0]
        return a.map((value, k) => value + (b[k] - value) * part)
    }
    Component.onCompleted: { from = goal; to = goal }
    onGoalChanged: {
        if (to.length == 0 || JSON.stringify(goal) == JSON.stringify(to)) return
        const now = Array.from({ length: Math.max(from.length, to.length) }, (_, i) => look(i))
        moves.stop()
        part = 0
        from = now
        to = goal
        moves.start()
    }
    Anim { id: moves; target: root; property: "part"; from: 0; to: 1; onFinished: root.from = root.to }

    function go(id) { Hyprland.dispatch(`hl.dsp.focus({ workspace = ${id} })`) }

    // Where a square starts, all counted from the same moment
    readonly property int space: Settings.px(6)
    readonly property int small: Settings.dot(8)
    readonly property int wide: Settings.dot(22)
    function size(i) { const now = look(i); return small * now[1] + (wide - small) * now[0] }
    function start(i) { let x = 0; for (let k = 0; k < i; k++) x += size(k) + space; return x }

    implicitWidth: start(squares.count)
    implicitHeight: Settings.control

    Repeater {
        id: squares
        // Those that go stay until they are gone
        model: ScriptModel { values: Array.from({ length: Math.max(root.from.length, root.to.length) }, (_, i) => i + 1) }

        // The space around a square belongs to it, so it's easy to hit
        Pressable {
            id: one
            required property int modelData
            focusPolicy: Qt.NoFocus
            tip: "Workspace " + modelData
            x: root.start(modelData - 1)
            width: root.size(modelData - 1) + root.space
            height: Settings.control
            onClicked: root.go(modelData)

            contentItem: Item {
                Rectangle {
                    x: Math.floor(root.space / 2)
                    anchors.verticalCenter: parent.verticalCenter
                    width: one.width - root.space
                    height: root.small
                    radius: Settings.radiusMark
                    color: Colors.text
                    opacity: root.look(one.modelData - 1)[2]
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
