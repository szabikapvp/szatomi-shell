import QtQuick

import qs.components
import qs.config
import qs.utils

// What every box on the board is made of: white, or black when it's on. `w` and `h` are its size in cells. A click does
// what it's for. The board itself notices when it's held
Pressable {
    id: root

    property int w: 1
    property int h: 1
    // One cell high and long enough for more beside what it says at the left, which starts at `aside`
    readonly property bool lengthy: h == 1 && w > 2
    readonly property int aside: Settings.cell * 2 + Settings.space3
    property bool on: false
    property bool round: false
    property var ground: on ? Colors.black : Colors.plain
    // A box that only shows something and has no page doesn't react
    property bool acts: true
    pointer: acts ? Qt.PointingHandCursor : Qt.ArrowCursor

    signal pageRequested(string page)
    // Something was opened that takes the place of the panel
    signal done()

    radius: round ? width / 2 : Settings.radiusBox
    focusPolicy: acts ? Qt.StrongFocus : Qt.NoFocus
    tone: Colors.ground

    background: Rectangle {
        radius: root.radius
        color: root.on ? (root.lit && root.acts ? Colors.inverseHover : Colors.inverse) : root.lit && root.acts ? Colors.surfaceHover : Colors.surface
        Behavior on color { ColorAnim {} }
    }
}
