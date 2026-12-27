import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

import qs.components
import qs.config
import qs.services

// What was copied, and the emoji. Opens at the pointer: Wayland tells nobody else where the text cursor is
PanelWindow {
    id: root

    property string page: "clipboard"
    property point pointer
    property bool placed: false
    property bool open: false
    readonly property int away: Settings.space3
    readonly property int most: Math.min(Settings.px(440), height - away * 2)

    signal finished()

    screen: Quickshell.screens.find(screen => screen.name == Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open || !placed ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function leave() { open = false }

    Process {
        running: true
        command: ["hyprctl", "cursorpos", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let at = { x: root.width / 2, y: root.height / 2 }
                try { const read = JSON.parse(text); at = { x: read.x - root.screen.x, y: read.y - root.screen.y } } catch (error) {}
                root.pointer = Qt.point(at.x, at.y)
                root.placed = true
                root.open = true
            }
        }
    }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: root.leave() }

    Grow {
        id: grow
        anchors.fill: parent
        open: root.open
        bounces: false
        ring: Settings.ring
        from: Qt.rect(root.pointer.x, root.pointer.y, 1, 1)
        onShowingChanged: if (!showing && root.placed && !root.open) root.finished()

        readonly property int wide: Settings.wide(360)
        readonly property int high: Math.min(root.most, page.implicitHeight + Settings.space3 * 2)
        // Below the pointer, above it when there's more room
        goal: {
            const below = root.pointer.y + Settings.space3
            const x = Math.max(root.away, Math.min(root.width - wide - root.away, root.pointer.x))
            const y = below + high <= root.height - root.away ? below : Math.max(root.away, Math.min(root.pointer.y - Settings.space3, root.height - root.away) - high)
            return Qt.rect(Math.round(x), Math.round(y), wide, high)
        }

        FocusScope {
            id: page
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
                Field { id: finder; focus: true; keysFirst: page; width: parent.width - tabs.width - parent.spacing; glyph: "search"; hint: "Search" }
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
                onPicked: sign => { Clipboard.useSign(sign); root.leave() }
            }
        }
    }
}
