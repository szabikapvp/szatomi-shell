import QtQuick

import qs.components
import qs.config
import qs.services

// An empty note at the pointer. What you write is kept as you write it. All notes are in the same panel
PointerPanel {
    id: root

    property bool all: false
    // The note that is written, empty until its first letter
    property string note: ""
    property int marked: 0
    wide: Settings.wide(320)
    high: top.height + Settings.space2 + Settings.space3 * 2 + (all ? Math.max(Settings.row, rows.height) : Math.max(Settings.px(160), input.implicitHeight))

    function write(id) {
        note = ""
        input.text = Notes.list.find(one => one.id == id)?.text ?? ""
        note = id
        all = false
        input.cursorPosition = input.text.length
        input.forceActiveFocus()
    }
    function list() { all = true; marked = Math.max(0, Notes.list.findIndex(one => one.id == note)); listed.forceActiveFocus() }
    function drop(id) {
        const removed = Notes.remove(id)
        if (id == note) { note = ""; input.text = "" }
        Notifications.send({ app: "Notes", glyph: "note", title: "Notes", body: title(removed.note.text) + " is deleted.", button: { text: "Undo", done: "It's back", run: () => Notes.restore(removed) } })
    }
    function title(text) { return text.trim().split("\n")[0] || "An empty note" }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.leave()

        Item {
            id: top
            x: Settings.space3
            y: Settings.space3
            width: parent.width - x * 2
            height: Settings.control
            StyledText { anchors.verticalCenter: parent.verticalCenter; kind: "h3"; text: root.all ? "Notes" : root.note == "" ? "New note" : "Note" }
            Row {
                anchors.right: parent.right
                spacing: Settings.space1
                Button { visible: !root.all && root.note != ""; kind: "quiet"; glyph: "delete"; tip: "Delete"; onClicked: { root.drop(root.note); input.forceActiveFocus() } }
                Button { visible: root.all || root.note != ""; kind: "quiet"; glyph: "add"; tip: "New note"; tipKeys: ["Ctrl", "N"]; onClicked: root.write("") }
                Button { visible: !root.all && Notes.list.length > 0; kind: "quiet"; glyph: "text-bullet-list"; tip: "All notes"; tipKeys: ["Ctrl", "L"]; onClicked: root.list() }
            }
        }
        Shortcut { sequence: "Ctrl+N"; onActivated: root.write("") }
        Shortcut { sequence: "Ctrl+L"; onActivated: root.list() }

        Scroller {
            id: page
            visible: !root.all
            x: Settings.space3
            y: top.y + top.height + Settings.space2
            width: parent.width - x * 2
            height: parent.height - y - Settings.space3
            contentHeight: input.height

            TextEdit {
                id: input
                focus: !root.all
                width: page.width
                height: Math.max(page.height, implicitHeight)
                wrapMode: TextEdit.Wrap
                textFormat: TextEdit.PlainText
                renderType: Text.NativeRendering
                font: example.font
                color: Colors.text
                selectionColor: Colors.plain.selected
                selectedTextColor: Colors.plain.textOnSelected
                selectByMouse: true
                Accessible.name: "Note"
                onTextChanged: {
                    const saved = Notes.list.find(one => one.id == root.note)
                    if (root.all || (saved?.text ?? "") == text) return
                    if (saved && text.trim() == "") { Notes.remove(root.note); root.note = "" }
                    else if (saved) Notes.edit(root.note, text)
                    else if (text.trim() != "") root.note = Notes.add(text)
                }
                // The line that is written stays in sight
                onCursorRectangleChanged: {
                    const line = cursorRectangle
                    if (line.y < page.contentY) page.contentY = line.y
                    else if (line.y + line.height > page.contentY + page.height) page.contentY = line.y + line.height - page.height
                }
                StyledText { id: example; visible: input.text == ""; quiet: true; text: "Write something." }
            }
        }

        FocusScope {
            id: listed
            visible: root.all
            focus: root.all
            anchors.fill: page
            anchors.margins: -Settings.space2
            anchors.topMargin: 0
            anchors.bottomMargin: 0
            Keys.onPressed: event => {
                const one = Notes.list[root.marked]
                if (event.key == Qt.Key_Down) root.marked = Math.min(Notes.list.length - 1, root.marked + 1)
                else if (event.key == Qt.Key_Up) root.marked = Math.max(0, root.marked - 1)
                else if (one && [Qt.Key_Return, Qt.Key_Enter].includes(event.key)) root.write(one.id)
                else if (one && event.key == Qt.Key_Delete) { root.drop(one.id); root.marked = Math.max(0, Math.min(root.marked, Notes.list.length - 1)) }
                else return
                const top = root.marked * Settings.row
                if (top < scroll.contentY) scroll.contentY = top
                else if (top + Settings.row > scroll.contentY + scroll.height) scroll.contentY = top + Settings.row - scroll.height
                event.accepted = true
            }
            Scroller {
                id: scroll
                anchors.fill: parent
                contentHeight: rows.height
                Column {
                    id: rows
                    width: parent.width
                    Repeater {
                        model: root.all ? Notes.list : []
                        ListRow {
                            id: row
                            required property var modelData
                            required property int index
                            width: parent.width
                            leftPadding: Settings.space2
                            rightPadding: Settings.space2
                            focusPolicy: Qt.NoFocus
                            highlighted: index == root.marked
                            text: root.title(modelData.text)
                            onClicked: root.write(modelData.id)
                            StyledText { visible: !row.hovered; anchors.verticalCenter: parent.verticalCenter; kind: "label"; quiet: true; text: Clock.ago(new Date(row.modelData.time)) }
                            Button { visible: row.hovered || hovered; anchors.verticalCenter: parent.verticalCenter; focusPolicy: Qt.NoFocus; small: true; kind: "quiet"; glyph: "delete"; tip: "Delete"; onClicked: root.drop(row.modelData.id) }
                        }
                    }
                    StyledText { visible: Notes.list.length == 0; x: Settings.space2; height: Settings.row; quiet: true; text: "Nothing written yet." }
                }
            }
        }
    }
}
