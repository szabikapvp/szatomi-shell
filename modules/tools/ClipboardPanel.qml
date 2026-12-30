import QtQuick

import qs.components
import qs.config
import qs.services

// What was copied, and the emoji
PointerPanel {
    id: root

    property string page: "clipboard"
    lends: Clipboard.giving
    high: content.implicitHeight + Settings.space3 * 2

    FocusScope {
        id: content
        anchors.fill: parent
        focus: true
        readonly property Item list: root.page == "clipboard" ? copied : signs
        implicitHeight: top.height + Settings.space2 + list.implicitHeight

        Keys.onPressed: event => {
            if (event.key == Qt.Key_Escape) { if (finder.text != "") finder.text = ""; else root.leave() }
            else if (event.key == Qt.Key_Tab || event.key == Qt.Key_Backtab) root.page = root.page == "clipboard" ? "emoji" : "clipboard"
            // In the middle of a word it belongs to the word
            else if (event.key == Qt.Key_Delete && finder.input.cursorPosition < finder.text.length || !list.press(event)) return
            event.accepted = true
        }

        Row {
            id: top
            x: Settings.space3
            y: Settings.space3
            width: parent.width - x * 2
            spacing: Settings.space2
            Tabs {
                id: tabs
                focusPolicy: Qt.NoFocus
                tabs: [{ value: "clipboard", text: "Clipboard" }, { value: "emoji", text: "Emoji" }]
                current: root.page
                onPicked: value => { root.page = value; finder.forceActiveFocus() }
            }
            Field { id: finder; focus: true; keysFirst: content; width: parent.width - tabs.width - parent.spacing; glyph: "search"; hint: "Search" }
        }

        CopiedList {
            id: copied
            visible: root.page == "clipboard"
            x: Settings.space3
            y: top.y + top.height + Settings.space2
            width: parent.width - x * 2
            height: parent.height - y - Settings.space3
            search: finder.text.trim().toLowerCase()
            onPicked: entry => { Clipboard.copy(entry); Clipboard.paste(); root.leave() }
        }
        SignGrid {
            id: signs
            visible: root.page == "emoji"
            x: Settings.space3
            y: copied.y
            width: copied.width
            height: copied.height
            search: copied.search
            active: visible
            onPicked: (sign, last) => { Clipboard.useSign(sign); if (last) root.leave() }
        }
    }
}
