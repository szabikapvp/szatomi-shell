import QtQuick
import QtQuick.Templates as T

import qs.components
import qs.config
import qs.services

// Emoji and symbols in a grid of small cells, the ones used last at the beginning. The name is in the bottom line
Item {
    id: root

    property string search: ""
    property bool active: false
    property int at: 0
    onActiveChanged: if (active) Clipboard.loadSigns()
    onSearchChanged: at = 0
    readonly property int columns: Math.floor(width / Settings.wide(30))
    readonly property var shown: {
        if (!active || !Clipboard.signs) return []
        const all = Clipboard.signs.emoji.concat(Clipboard.signs.symbols)
        if (search == "") return Array.from(Clipboard.recentEmoji).concat(all)
        const words = search.split(/\s+/)
        const rank = sign => sign[1].toLowerCase() == search ? -1 : sign[1].toLowerCase().startsWith(search) ? 0 : (" " + sign[1].toLowerCase()).includes(" " + search) ? 1 : 2
        return all.filter(sign => words.every(word => (sign[1] + " " + sign[2]).toLowerCase().includes(word))).map((sign, i) => ({ sign: sign, rank: rank(sign), i: i }))
            .sort((a, b) => a.rank - b.rank || a.i - b.i).map(one => one.sign)
    }

    signal picked(var sign)

    implicitHeight: Settings.px(360)

    function press(event) {
        const by = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -columns, [Qt.Key_Down]: columns }[event.key]
        if (by) { const next = at + by; if (next >= 0 && next < shown.length) at = next; grid.positionViewAtIndex(at, GridView.Contain); return true }
        if ((event.key == Qt.Key_Return || event.key == Qt.Key_Enter) && shown[at]) { picked(shown[at]); return true }
        return false
    }

    GridView {
        id: grid
        width: parent.width
        height: parent.height - name.height - Settings.space2
        clip: true
        interactive: false
        cellWidth: Math.floor(width / root.columns)
        cellHeight: Settings.wide(30)
        model: root.shown
        T.ScrollBar.vertical: ScrollBar {}
        WheelHandler { onWheel: event => grid.contentY = Math.max(0, Math.min(Math.max(0, grid.contentHeight - grid.height), grid.contentY - (event.pixelDelta.y || event.angleDelta.y / 120 * grid.cellHeight * 3))) }
        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            width: grid.cellWidth
            height: grid.cellHeight
            Rectangle { anchors.fill: parent; radius: Settings.radiusSm; color: cell.index == root.at ? Colors.plain.control : "transparent" }
            // Not StyledText: the sign comes from the emoji font
            Text { anchors.centerIn: parent; text: cell.modelData[0]; color: Colors.text; font.pixelSize: Math.round(18 * Settings.textFactor); textFormat: Text.PlainText }
            MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: root.at = cell.index; onClicked: root.picked(cell.modelData) }
        }
    }
    StyledText { id: name; y: parent.height - height; x: Settings.space1; width: parent.width - x * 2; elide: Text.ElideRight; kind: "label"; quiet: true; text: root.shown[root.at]?.[1] ?? (root.active ? "Nothing found." : "") }
}
