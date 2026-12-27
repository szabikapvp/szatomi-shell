import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

import qs.components
import qs.config
import qs.services
import qs.utils
import "../settings/pages"

// The first start: light or dark, the wallpaper, Wi-Fi and five shortcuts to try, one on each screen. What's picked
// changes the desktop around it right away
PanelWindow {
    id: root

    property int at: 0
    property bool open: false
    // A computer without Wi-Fi isn't asked about it
    readonly property var steps: ["look", "wallpaper"].concat(Network.hasWifi ? ["wifi"] : [], ["shortcuts"])
    readonly property string step: steps[at]
    readonly property bool last: at == steps.length - 1
    readonly property var titles: ({ look: "Light or dark?", wallpaper: "What's behind your windows?", wifi: "Which Wi-Fi is yours?", shortcuts: "Try these five" })
    readonly property var actions: [
        { action: "controlcenter", key: "shortcutControlCenter", text: "Control center and search" },
        { action: "clipboard", key: "shortcutClipboard", text: "What you copied" },
        { action: "screenshot", key: "shortcutScreenshot", text: "Screenshot" },
        { action: "workspaces", key: "shortcutWorkspaces", text: "Other workspaces" },
        { action: "lock", key: "shortcutLock", text: "Lock the screen" }
    ]
    property var tried: []

    signal finished()

    screen: Displays.mainScreen ?? Quickshell.screens[0]
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    // The panel sits on the wallpaper and what the shortcuts open comes over it
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors { left: true; right: true; top: true; bottom: true }
    mask: Region { item: grow.box }

    Component.onCompleted: { Wallpaper.target = ""; Wallpaper.read(); open = true; keys.forceActiveFocus() }

    function go(by) {
        if (at + by >= steps.length) { leave(); return }
        at = Math.max(0, at + by)
        keys.forceActiveFocus()
    }
    // Asked once. It can be opened again from the launcher
    function leave() { Settings.set("firstStartDone", true); open = false }

    Connections {
        target: Shortcuts
        function onTriggered(action) { if (!root.tried.includes(action)) root.tried = root.tried.concat([action]) }
    }

    Grow {
        id: grow
        anchors.fill: parent
        open: root.open
        ring: Settings.ring
        radius: Settings.radiusBox
        from: Qt.rect(root.width / 2, root.height / 2, 1, 1)
        goal: {
            const wide = Math.min(Settings.wide(480), root.width - Settings.space4 * 2)
            const bar = Settings.barGap + Settings.bar, room = root.height - bar
            const high = Math.min(head.height + page.height + foot.height + Settings.space4 * 2 + Settings.space5 * 2, room - Settings.space3 * 2)
            return Qt.rect(Math.round((root.width - wide) / 2), Math.round((room - high) / 2) + (Settings.barOnTop ? bar : 0), wide, high)
        }
        onShowingChanged: if (!showing && !root.open) root.finished()

        FocusScope {
            id: keys
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                if (event.key == Qt.Key_Return || event.key == Qt.Key_Enter) root.go(1)
                else if (event.key == Qt.Key_Escape) root.leave()
                else if (event.key == Qt.Key_Left) root.go(-1)
                else if (event.key == Qt.Key_Right && !root.last) root.go(1)
                else return
                event.accepted = true
            }

            Column {
                id: head
                x: Settings.space4
                y: Settings.space4
                width: parent.width - x * 2
                spacing: Settings.space4
                Row {
                    spacing: Settings.dot(4)
                    Accessible.role: Accessible.StaticText
                    Accessible.name: `Step ${root.at + 1} of ${root.steps.length}`
                    Repeater {
                        model: root.steps.length
                        Rectangle { required property int index; width: Settings.dot(12); height: width; color: Colors.text; opacity: index <= root.at ? 1 : 0.14 }
                    }
                }
                StyledText { width: parent.width; wrapMode: Text.Wrap; kind: "h1"; text: root.titles[root.step] }
            }

            Scroller {
                id: view
                x: Settings.space4
                y: head.y + head.height + Settings.space5
                width: parent.width - x * 2
                height: foot.y - Settings.space5 - y
                contentHeight: page.height
                // The first choices keep the panel's height, so its buttons stay under the pointer
                Loader {
                    id: page
                    width: view.width
                    height: Math.max(Settings.px(280), item?.implicitHeight ?? 0)
                    sourceComponent: ({ look: look, wallpaper: wallpaper, wifi: wifi, shortcuts: shortcuts })[root.step]
                }
            }

            Item {
                id: foot
                x: Settings.space4
                y: parent.height - height - Settings.space4
                width: parent.width - x * 2
                height: Settings.control
                Button { visible: root.at > 0; kind: "quiet"; glyph: "arrow-left"; text: "Back"; onClicked: root.go(-1) }
                Row {
                    anchors.right: parent.right
                    spacing: Settings.space2
                    Button { visible: !root.last; text: "Skip all"; kind: "quiet"; onClicked: root.leave() }
                    Button { kind: "main"; text: root.last ? "Done" : "Next"; onClicked: root.go(1) }
                }
            }
        }
    }

    // LIGHT OR DARK

    Component {
        id: look
        Row {
            spacing: Settings.space3
            Repeater {
                model: [{ dark: false, text: "Light" }, { dark: true, text: "Dark" }]
                Pressable {
                    id: one
                    required property var modelData
                    readonly property var look: Colors.of(modelData.dark)
                    readonly property bool on: Settings.dark == modelData.dark
                    readonly property int frame: Settings.px(4)
                    width: (parent.width - Settings.space3) / 2
                    height: Math.min(Settings.px(280), view.height)
                    radius: Settings.radiusLg
                    text: modelData.text
                    // After a click Enter goes on instead of choosing it again
                    focusPolicy: Qt.TabFocus
                    Accessible.role: Accessible.RadioButton
                    Accessible.checked: on
                    onClicked: Settings.set("dark", modelData.dark)
                    background: Rectangle { radius: one.radius; color: one.on ? Colors.inverse : one.lit ? Colors.plain.controlHover : Colors.plain.control; Behavior on color { ColorAnim {} } }
                    contentItem: Item {
                        Rectangle {
                            x: one.frame
                            y: one.frame
                            width: parent.width - one.frame * 2
                            height: parent.height - Settings.row - one.frame * 2
                            radius: Settings.inner(one.radius, one.frame, Settings.radiusSm)
                            color: one.look.bg
                            Rectangle {
                                x: Settings.space3
                                y: Settings.space3
                                width: parent.width - x * 2
                                height: parent.height - y * 2
                                radius: Settings.radiusMd
                                color: one.look.surface
                                StyledText { anchors.centerIn: parent; kind: "display"; color: one.look.text; text: "Aa" }
                            }
                        }
                        StyledText { x: Settings.space3; y: parent.height - Settings.row + (Settings.row - height - one.frame) / 2; kind: "action"; text: one.text; color: one.on ? Colors.textOnInverse : Colors.text }
                    }
                }
            }
        }
    }

    // THE WALLPAPER

    Component {
        id: wallpaper
        Grid {
            id: grid
            columns: 3
            spacing: Settings.space3
            readonly property int each: Math.floor((width - spacing * (columns - 1)) / columns)
            Repeater {
                // The rest is in the selector
                model: Wallpaper.choices.slice(0, 6)
                Pressable {
                    id: tile
                    required property var modelData
                    readonly property bool on: Wallpaper.selected == modelData.value
                    width: grid.each
                    height: Math.round(width * 9 / 16) + Settings.space1 + Settings.tag
                    radius: Settings.radiusMd
                    Accessible.name: modelData.text
                    // After a click Enter goes on instead of choosing it again
                    focusPolicy: Qt.TabFocus
                    Accessible.role: Accessible.RadioButton
                    Accessible.checked: on
                    onClicked: { const middle = mapToItem(null, width / 2, height / 2); Wallpaper.display = root.screen.name; Wallpaper.from = Qt.point(middle.x, middle.y); Wallpaper.set(modelData.value) }
                    contentItem: Item {
                        ClippingRectangle { width: tile.width; height: Math.round(width * 9 / 16); radius: tile.radius; color: Colors.surface; WallpaperPicture { anchors.fill: parent; file: tile.modelData.value; waits: true } }
                        Rectangle { width: tile.width; height: Math.round(width * 9 / 16); radius: tile.radius; color: "transparent"; border.width: Settings.hairline; border.color: tile.lit ? Colors.text : Colors.plain.line }
                        Rectangle {
                            y: parent.height - height
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: name.width + Settings.space2 * 2
                            height: Settings.tag
                            radius: Settings.radiusSm
                            color: tile.on ? Colors.inverse : "transparent"
                            StyledText { id: name; anchors.centerIn: parent; width: Math.min(implicitWidth, tile.width - Settings.space2 * 2); elide: Text.ElideRight; kind: "label"; tone: tile.on ? Colors.black : Colors.plain; quiet: !tile.on; text: tile.modelData.text }
                        }
                    }
                }
            }
        }
    }

    // WI-FI

    Component { id: wifi; NetworkPage {} }

    // FIVE SHORTCUTS

    Component {
        id: shortcuts
        Column {
            Repeater {
                model: root.actions
                Item {
                    id: line
                    required property var modelData
                    readonly property bool did: root.tried.includes(modelData.action)
                    width: parent.width
                    height: Settings.rowTall
                    Rectangle { width: parent.width; height: Settings.hairline; color: Colors.plain.line }
                    Rectangle { id: done; anchors.verticalCenter: parent.verticalCenter; width: Settings.dot(12); height: width; color: Colors.text; opacity: line.did ? 1 : 0.14; Behavior on opacity { Fade {} } }
                    StyledText { x: done.width + Settings.space3; anchors.verticalCenter: parent.verticalCenter; text: line.modelData.text }
                    KeyCaps { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; tone: Colors.plain; keys: Shortcuts.keys(Settings.value(line.modelData.key)) }
                    Accessible.role: Accessible.ListItem
                    Accessible.name: modelData.text + (did ? ", tried" : "")
                }
            }
        }
    }
}
