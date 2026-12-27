import QtQuick

import qs.config
import qs.utils

// A tick box with its words
Pressable {
    id: root

    property bool on: false
    signal toggle()

    onClicked: toggle()
    implicitHeight: Settings.row
    implicitWidth: box.width + Settings.space2 + words.implicitWidth
    Accessible.role: Accessible.CheckBox
    Accessible.checked: on

    contentItem: Item {
        Rectangle {
            id: box
            anchors.verticalCenter: parent.verticalCenter
            width: Settings.px(16)
            height: width
            radius: Settings.radiusSm
            color: root.on ? root.tone.selected : root.tone.controlOff
            Behavior on color { ColorAnim {} }
            Icon { visible: root.on; anchors.centerIn: parent; size: Settings.px(12); name: "checkmark"; color: root.tone.textOnSelected }
        }
        StyledText { id: words; x: box.width + Settings.space2; anchors.verticalCenter: parent.verticalCenter; text: root.text; color: root.enabled ? root.tone.text : root.tone.faint }
    }
}
