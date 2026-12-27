import QtQuick
import QtQuick.Templates as T

import qs.config
import qs.utils

// What everything you can press is made of. It reacts when you press and acts when you let go, gets 4 px smaller while
// pressed, and shows the ring only to the keyboard. Enter does the same as a click, Space comes from the button itself
T.AbstractButton {
    id: root

    property var tone: Colors.plain
    property real radius: Settings.radiusMd
    // Name and keys for the tooltip
    property string tip: ""
    property var tipKeys: []
    readonly property bool lit: enabled && (hovered || visualFocus)

    // The pointer over it
    property int pointer: Qt.PointingHandCursor

    signal rightClicked(real x, real y)
    signal middleClicked()

    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    implicitWidth: implicitContentWidth + leftPadding + rightPadding
    implicitHeight: implicitContentHeight + topPadding + bottomPadding

    Accessible.name: text != "" ? text : tip

    scale: down && width > 0 ? 1 - Settings.px(4) / Math.max(width, height) : 1
    Behavior on scale { Anim {} }

    Keys.onReturnPressed: event => press(event)
    Keys.onEnterPressed: event => press(event)

    function press(event) {
        if (!event.isAutoRepeat) root.click()
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: point => root.rightClicked(point.position.x, point.position.y)
    }

    TapHandler {
        acceptedButtons: Qt.MiddleButton
        onTapped: root.middleClicked()
    }

    HoverHandler { cursorShape: root.enabled ? root.pointer : Qt.ArrowCursor }
    FocusRing {}
    Tooltip { text: root.tip; keys: root.tipKeys }
}
