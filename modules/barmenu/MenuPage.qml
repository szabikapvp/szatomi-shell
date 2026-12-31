import QtQuick

import qs.components
import qs.config

// The inside of a bar menu: 320 wide, 16 around, groups 16 apart. Wider with larger text, so nothing gets cramped
FocusScope {
    id: root

    readonly property int usual: Math.round(Settings.px(320) * (1 + (Settings.textScale - 100) / 200))
    property int wide: usual
    readonly property int inner: wide - Settings.space4 * 2
    default property alias content: column.data

    implicitWidth: wide
    implicitHeight: column.implicitHeight + Settings.space4 * 2

    // Too tall for the screen, at large sizes on a small display, all of it scrolls
    Scroller {
        anchors.fill: parent
        contentHeight: root.implicitHeight

        Column {
            id: column
            x: Settings.space4
            y: Settings.space4
            width: root.inner
            spacing: Settings.space4
        }
    }
}
