import QtQuick

import qs.config

// The keyboard ring around its parent. Also scrolls the parent into view, so the keyboard never lands on something hidden
Rectangle {
    id: root

    property Item target: parent
    property real targetRadius: target?.radius ?? Settings.radiusMd
    property bool shown: target?.visualFocus ?? false
    property var tone: target?.tone ?? Colors.plain
    readonly property int away: Settings.focusRing * 2

    anchors.fill: parent
    anchors.margins: -away
    radius: targetRadius + away
    z: 10
    color: "transparent"
    border.width: Settings.focusRing
    border.color: tone.ring
    visible: shown

    onShownChanged: if (shown) reveal()

    function reveal() {
        let view = target.parent
        while (view && view.contentY === undefined) view = view.parent
        if (!view || view.contentHeight <= view.height) return
        const margin = Settings.space3
        const top = target.mapToItem(view.contentItem, 0, 0).y - margin
        const bottom = top + target.height + margin * 2
        if (top < view.contentY) view.contentY = Math.max(0, top)
        else if (bottom > view.contentY + view.height) view.contentY = Math.min(view.contentHeight, bottom) - view.height
    }
}
