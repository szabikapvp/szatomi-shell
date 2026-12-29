import QtQuick

import qs.config

// A white box with a title and what belongs together
Rectangle {
    id: root

    property string title: ""
    property int spacing: 0
    default property alias content: column.data
    // Not below 0 while the window has no size yet: what counts by its width would count backwards
    readonly property int inner: Math.max(0, width - Settings.space4 * 2)

    // How much an item keeps free above or below what can be seen of it. It counts as padding, so that is the same on all sides
    function spare(item, end) {
        if (item?.spare !== undefined) return item.spare
        if (item instanceof Loader) return spare(item.item, end)
        if (!(item instanceof Column)) return 0
        const seen = Array.from(item.children).filter(child => child.visible && child.height > 0)
        return (end ? item.bottomPadding : item.topPadding) + spare(seen[end ? seen.length - 1 : 0], end)
    }

    width: parent?.width ?? 0
    implicitHeight: column.y + column.height + Settings.space4 - spare(column, true)
    radius: Settings.radiusBox
    color: Colors.surface

    // Held here nothing under it is meant, like the panel that can be dragged
    MouseArea { anchors.fill: parent; cursorShape: Qt.ArrowCursor }

    Column {
        id: column
        x: Settings.space4
        y: Settings.space4 - root.spare(column, false)
        width: root.inner
        spacing: root.spacing
        StyledText { visible: root.title != ""; width: parent.width; bottomPadding: Settings.space1; kind: "h3"; elide: Text.ElideRight; text: root.title }
    }
}
