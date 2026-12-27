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

    width: parent?.width ?? 0
    implicitHeight: column.height + Settings.space3 * 2
    radius: Settings.radiusBox
    color: Colors.surface

    Column {
        id: column
        x: Settings.space4
        y: Settings.space3
        width: root.inner
        spacing: root.spacing
        StyledText { visible: root.title != ""; width: parent.width; bottomPadding: Settings.space1; kind: "h3"; elide: Text.ElideRight; text: root.title }
    }
}
