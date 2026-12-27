import QtQuick
import Quickshell

import qs.components
import qs.config
import qs.services

// The list of the launcher, right on the panel, the selected row black. Seven rows fit and the eighth is cut in half, so it's clear that
// there are more
Item {
    id: root

    property var results: []
    property int marked: 0
    // Without the keyboard on it nothing is black: the suggestions above the board
    property bool active: true
    readonly property var chosen: active ? results[marked] ?? null : null

    signal picked(int index)

    onResultsChanged: { marked = Math.max(0, Math.min(marked, results.length - 1)); show() }
    onMarkedChanged: show()

    function move(by) { marked = Math.max(0, Math.min(results.length - 1, marked + by)) }
    function show() {
        const row = rows.itemAt(marked)
        if (!row) return
        if (row.y < view.contentY) view.contentY = row.y
        else if (row.y + row.height > view.contentY + view.height) view.contentY = row.y + row.height - view.height
    }

    // More may still come, so it doesn't get shorter until it's sure
    property bool settling: false
    readonly property real needed: Math.min(list.height, Settings.row * 7.5)
    property real held: 0
    onNeededChanged: if (!settling) held = needed
    onSettlingChanged: held = settling ? implicitHeight : needed

    implicitHeight: settling ? Math.max(needed, held) : needed

    Scroller {
        id: view
        anchors.fill: parent
        tone: Colors.ground
        contentHeight: list.height

        Column {
            id: list
            width: parent.width
            Repeater {
                id: rows
                model: root.results
                ListRow {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property string picture: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""
                    focusPolicy: Qt.NoFocus
                    width: list.width
                    implicitHeight: modelData.large ? Settings.rowTall : Settings.row
                    tone: Colors.ground
                    // Icon and name stand below those of the field
                    leftPadding: Settings.px(14)
                    rightPadding: Settings.space4
                    glyph: picture == "" ? modelData.glyph : ""
                    text: modelData.large ? "" : modelData.name
                    side: modelData.kind
                    on: root.active && index == root.marked
                    lead: Item {
                        visible: row.picture != ""
                        width: visible ? Settings.iconSize + Settings.space2 - Settings.space3 : 0
                        height: Settings.iconSize
                        Image { x: (Settings.iconSize - width) / 2; y: x; width: Settings.px(18); height: width; source: row.picture; sourceSize: Qt.size(36, 36) }
                    }
                    onClicked: { root.marked = index; root.picked(index) }

                    StyledText { visible: row.modelData.large ?? false; x: Settings.px(14) + Settings.iconSize + Settings.space2; anchors.verticalCenter: parent.verticalCenter; kind: "num"; text: row.modelData.name; color: row.ink; parent: row }
                }
            }
        }
    }
}
