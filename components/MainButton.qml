import QtQuick

import qs.config
import qs.utils

// The round red button that starts something that keeps running, like play or record. One in a view
Pressable {
    id: root

    property string glyph: ""
    property bool large: false

    implicitWidth: Settings.px(large ? 76 : 48)
    implicitHeight: implicitWidth
    radius: width / 2

    background: Rectangle {
        radius: root.radius
        color: root.lit ? Colors.accentHover : Colors.accent
        Behavior on color { ColorAnim {} }
    }
    contentItem: Item {
        Icon { anchors.centerIn: parent; name: root.glyph; filled: true; size: Settings.px(root.large ? 32 : 24); color: Colors.textOnAccent }
    }
}
