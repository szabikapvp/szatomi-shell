import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.components
import qs.config
import qs.services

// The whole screen in large words. Lock and sleep happen at once, the others are held until the word has filled
PanelWindow {
    id: root

    readonly property var words: [
        { text: "Lock", run: () => Locker.lock(false) },
        { text: "Sleep", run: () => Power.run("sleep") },
        { text: "Restart", held: true, run: () => Power.run("restart") },
        { text: "Shut down", held: true, run: () => Power.run("off") }
    ].concat(Power.hasFirmware ? [{ text: "Restart into BIOS", held: true, run: () => Power.run("firmware") }] : [])
    property int at: 0
    property bool holding: false
    property real filled: 0

    signal finished()

    screen: Quickshell.screens.find(screen => screen.name == Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    color: Colors.bg
    exclusionMode: ExclusionMode.Ignore
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function choose(index) { if (index != at) { at = index; filled = 0; holding = false } }
    function start() { if (words[at].held) holding = true; else { words[at].run(); finished() } }

    FrameAnimation {
        running: root.holding || root.filled > 0
        // Empties much faster than it fills
        onTriggered: {
            root.filled = Math.max(0, Math.min(1, root.filled + frameTime * 1000 / (root.holding ? Settings.powerHoldTime : -120)))
            if (root.filled < 1 || !root.holding) return
            root.holding = false
            root.words[root.at].run()
            root.finished()
        }
    }

    MouseArea { anchors.fill: parent; onClicked: root.finished() }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            const count = root.words.length
            if (event.isAutoRepeat) {}
            else if (event.key == Qt.Key_Escape) root.finished()
            else if (event.key == Qt.Key_Down || event.key == Qt.Key_Tab) root.choose((root.at + 1) % count)
            else if (event.key == Qt.Key_Up || event.key == Qt.Key_Backtab) root.choose((root.at + count - 1) % count)
            else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) root.start()
            else {
                // The next word that starts with the letter
                const letter = event.text.toLowerCase()
                for (let i = 1; letter != "" && i <= count; i++) {
                    const index = (root.at + i) % count
                    if (root.words[index].text.toLowerCase().startsWith(letter)) { root.choose(index); break }
                }
            }
            event.accepted = true
        }
        Keys.onReleased: event => { if (!event.isAutoRepeat && [Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) root.holding = false }

        Column {
            id: list
            x: Settings.px(48)
            anchors.verticalCenter: parent.verticalCenter
            // Smaller where five words don't fit
            scale: Math.min(1, (parent.height - Settings.px(48)) / Math.max(1, height), (parent.width - x * 2) / Math.max(1, width))
            transformOrigin: Item.Left

            Repeater {
                model: root.words
                Item {
                    id: one
                    required property var modelData
                    required property int index
                    readonly property bool on: index == root.at
                    width: word.width + (note.visible ? note.width + Settings.space5 : 0)
                    height: Math.max(word.height, Settings.px(80))
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.text

                    StyledText { id: word; anchors.verticalCenter: parent.verticalCenter; kind: "numLg"; text: one.modelData.text; color: one.on ? Colors.text : Colors.faint }
                    Item {
                        visible: one.on && root.filled > 0
                        y: word.y
                        width: word.width * root.filled
                        height: word.height
                        clip: true
                        StyledText { kind: "numLg"; text: one.modelData.text; color: Colors.error }
                    }
                    StyledText {
                        id: note
                        anchors { left: word.right; leftMargin: Settings.space5; baseline: word.baseline }
                        visible: one.on && text != ""
                        kind: "body"
                        quiet: true
                        text: one.modelData.held ? Power.warning : ""
                    }
                    MouseArea {
                        width: word.width
                        height: parent.height
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.choose(one.index)
                        onPressed: { root.choose(one.index); if (one.modelData.held) root.holding = true }
                        onReleased: root.holding = false
                        onCanceled: root.holding = false
                        onClicked: if (!one.modelData.held) root.start()
                    }
                }
            }
        }
    }
}
