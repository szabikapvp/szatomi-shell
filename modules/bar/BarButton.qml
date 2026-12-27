import QtQuick

import qs.components
import qs.config
import qs.utils

// What stands on the bar and opens a menu. Black while its menu is open, because then it's on
Pressable {
    id: root

    property string glyph: ""
    property bool open: false
    // What the tooltip says while the menu, which has it all, isn't open
    property string says: ""
    // The short list of a right click, as a function that gives the entries
    property var choices: null
    readonly property color ink: open ? Colors.textOnInverse : Colors.text

    focusPolicy: Qt.NoFocus
    tip: open ? "" : says
    tone: Colors.ground
    implicitHeight: Settings.control
    // An icon alone has the same space on all four sides
    implicitWidth: glyph != "" ? implicitHeight : implicitContentWidth + Settings.space2 * 2

    onRightClicked: (x, y) => { if (choices) { menu.entries = choices(); menu.openAt(x, y) } }
    Menu { id: menu; target: root }

    background: Rectangle {
        radius: root.radius
        color: root.open ? Colors.inverse : root.lit ? Colors.control : Qt.alpha(Colors.control, 0)
        Behavior on color { ColorAnim {} }
    }

    contentItem: Item {
        Icon { id: icon; anchors.centerIn: parent; name: root.glyph; filled: root.open; color: root.ink }
    }
}
