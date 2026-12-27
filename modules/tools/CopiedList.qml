import QtQuick
import Quickshell

import qs.components
import qs.config
import qs.services

// The things that were copied: text on one line, pictures, colors and files
Scroller {
    id: root

    property string search: ""
    property int at: 0
    readonly property var shown: Clipboard.entries.filter(entry => search == "" || entry.kind != "picture" && entry.text.toLowerCase().includes(search))
    onSearchChanged: at = 0
    onShownChanged: at = Math.max(0, Math.min(at, shown.length - 1))

    signal picked(var entry)

    implicitHeight: Math.max(Settings.row, column.height)
    contentHeight: column.height

    function press(event) {
        const entry = shown[at], held = event.modifiers & Qt.ControlModifier
        if (event.key == Qt.Key_Down) move(1)
        else if (event.key == Qt.Key_Up) move(-1)
        else if (event.key == Qt.Key_PageDown) move(8)
        else if (event.key == Qt.Key_PageUp) move(-8)
        else if (!entry) return false
        else if (event.key == Qt.Key_Return || event.key == Qt.Key_Enter) picked(entry)
        else if (held && event.key == Qt.Key_P) Clipboard.pin(entry)
        else if (event.key == Qt.Key_Delete) Clipboard.remove(entry)
        else return false
        return true
    }
    function move(by) {
        at = Math.max(0, Math.min(shown.length - 1, at + by))
        const row = rows.itemAt(at)
        if (!row) return
        if (row.y < contentY) contentY = row.y
        else if (row.y + row.height > contentY + height) contentY = row.y + row.height - height
    }

    Column {
        id: column
        width: root.width
        Repeater {
            id: rows
            model: root.shown
            Column {
                id: one
                required property var modelData
                required property int index
                readonly property bool on: index == root.at
                readonly property bool picture: modelData.kind == "picture"
                readonly property string color: /^#([0-9a-f]{6}|[0-9a-f]{3})$/i.test(modelData.text.trim()) ? modelData.text.trim() : ""
                readonly property var files: modelData.kind == "files" ? modelData.text.split(/\r?\n/).filter(line => line && !line.startsWith("#")).map(line => { try { return decodeURIComponent(line) } catch (error) { return line } }) : []
                readonly property color ink: on ? Colors.plain.textOnSelected : Colors.text
                width: column.width

                ListRow {
                    width: parent.width
                    height: one.picture ? Settings.px(72) + Settings.space2 * 2 : Settings.row
                    focusPolicy: Qt.NoFocus
                    on: one.on
                    onHoveredChanged: if (hovered) root.at = one.index
                    onClicked: root.picked(one.modelData)
                    glyph: one.picture || one.color != "" ? "" : one.modelData.pinned ? "pin" : one.files.length > 0 ? "document" : ""
                    lead: [
                        Image { visible: one.picture; source: one.picture ? "file://" + Clipboard.folder + "/" + one.modelData.id : ""; height: Settings.px(72); width: Math.min(Settings.wide(200), implicitHeight > 0 ? height * implicitWidth / implicitHeight : height); fillMode: Image.PreserveAspectFit; asynchronous: true; sourceSize.height: Settings.px(144) },
                        Rectangle { visible: one.color != ""; width: Settings.px(16); height: width; radius: Settings.radiusSm; color: one.color != "" ? one.color : "transparent" }
                    ]
                    text: one.picture ? "" : one.files.length > 1 ? one.files.length + " files" : one.files.length == 1 ? one.files[0].replace(/\/$/, "").split("/").pop() : one.modelData.text.trim().replace(/\s+/g, " ")
                    side: one.modelData.pinned && (one.picture || one.color != "") ? "Pinned" : one.modelData.pinned ? "" : Clock.ago(one.modelData.time)
                }
                // Under the last pinned one
                Item { visible: one.modelData.pinned && !(root.shown[one.index + 1]?.pinned ?? true); width: parent.width; height: Settings.space2; Divider { anchors.verticalCenter: parent.verticalCenter; width: parent.width } }
            }
        }
        StyledText { visible: root.shown.length == 0; x: Settings.padding; height: Settings.row; quiet: true; text: root.search == "" ? "Nothing copied yet." : "Nothing found." }
    }
}
