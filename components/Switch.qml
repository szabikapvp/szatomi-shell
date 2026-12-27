import QtQuick

import qs.config
import qs.utils

// On or off, in a row. Bind `on` and change what it stands for in onToggle
Pressable {
    id: root

    property bool on: false
    signal toggle()

    radius: Settings.px(7)
    implicitWidth: Settings.px(34)
    implicitHeight: Settings.px(20)
    onClicked: toggle()
    Accessible.role: Accessible.CheckBox
    Accessible.checked: on

    background: Rectangle {
        radius: root.radius
        color: root.on ? (root.lit ? root.tone.selectedHover : root.tone.selected) : root.lit ? root.tone.controlHover : root.tone.controlOff
        Behavior on color { ColorAnim {} }
    }

    contentItem: Item {
        Rectangle {
            readonly property int gap: Settings.px(3)
            x: root.on ? parent.width - width - gap : gap
            y: gap
            width: parent.height - gap * 2
            height: width
            radius: Settings.px(4)
            color: root.on ? root.tone.textOnSelected : root.enabled ? root.tone.text : root.tone.faint
            Behavior on x { Anim {} }
            Behavior on color { ColorAnim {} }
        }
    }
}
