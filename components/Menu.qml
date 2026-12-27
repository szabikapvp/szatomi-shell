import QtQuick

import qs.config

// Actions on a thing. `entries` are { icon, text, keys, danger, off, run }, where `off` says why it can't be used.
// openAt() starts at the pointer, cover() lays the first row over the button it came from
FloatWindow {
    id: root

    property var entries: []
    property int marked: -1

    function openAt(x, y) { at = Qt.point(x, y); start(-1) }
    function cover() { at = Qt.point(-Settings.space1, -Settings.space1); start(0) }

    function start(index) {
        marked = index
        open = true
        keyboard.forceActiveFocus()
    }

    function close() { open = false }

    function move(by) {
        marked = (marked + by + entries.length) % entries.length
    }

    function run(index) {
        const entry = entries[index]
        if (!entry || entry.off) return
        close()
        entry.run()
    }

    onDismissed: close()
    implicitWidth: Math.max(Settings.px(160), list.widest) + Settings.space1 * 2
    implicitHeight: list.height + Settings.space1 * 2

    Item {
        id: keyboard
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if (event.key == Qt.Key_Escape) root.close()
            else if (event.key == Qt.Key_Down) root.move(1)
            else if (event.key == Qt.Key_Up) root.marked < 0 ? root.move(0) : root.move(-1)
            else if (event.key == Qt.Key_Home) root.marked = 0
            else if (event.key == Qt.Key_End) root.marked = root.entries.length - 1
            else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) root.run(root.marked)
            else return
            event.accepted = true
        }

        Column {
            id: list
            x: Settings.space1
            y: Settings.space1
            width: parent.width - Settings.space1 * 2
            readonly property real widest: {
                let most = 0
                for (let i = 0; i < rows.count; i++) most = Math.max(most, rows.itemAt(i)?.wanted ?? 0)
                return Math.ceil(most)
            }

            Repeater {
                id: rows
                model: root.entries

                Column {
                    id: entry
                    required property var modelData
                    required property int index
                    readonly property real wanted: row.implicitWidth
                    width: list.width

                    // Deleting is below a faint line
                    Item {
                        visible: entry.modelData.danger === true && entry.index > 0
                        width: parent.width
                        height: Settings.space1 * 2 + Settings.hairline
                        Rectangle { y: Settings.space1; width: parent.width; height: Settings.hairline; color: Colors.floating.line }
                    }

                    FloatRow {
                        id: row
                        width: parent.width
                        glyph: entry.modelData.icon ?? ""
                        text: entry.modelData.text
                        side: entry.modelData.off ?? ""
                        keys: entry.modelData.off ? [] : entry.modelData.keys ?? []
                        danger: entry.modelData.danger ?? false
                        usable: !entry.modelData.off
                        marked: entry.index == root.marked
                        onEntered: root.marked = entry.index
                        onClicked: root.run(entry.index)
                    }
                }
            }
        }
    }
}
