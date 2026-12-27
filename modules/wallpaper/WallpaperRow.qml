import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets

import qs.components
import qs.config
import qs.services

// The wallpapers in one row at the bottom of the screen. The real one changes while you choose: with the arrows, or with
// a click, where its squares start. Enter or a click beside it keeps it, Esc brings back the last one
PanelWindow {
    id: root

    property bool open: false
    property var before: null
    readonly property int away: Settings.panelGap
    readonly property var choices: Wallpaper.choices
    readonly property int at: choices.findIndex(choice => choice.value == (Wallpaper.file || Wallpaper.selected))
    readonly property bool dotted: Wallpaper.selected.startsWith("dots")
    readonly property var displays: Displays.current.filter(config => !config.disabled)

    signal finished()

    screen: Quickshell.screens.find(screen => Wallpaper.target != "" && screen.name == Displays.current.find(config => config.key == Wallpaper.target)?.name)
        ?? Quickshell.screens.find(screen => screen.name == Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Component.onCompleted: {
        before = { all: Settings.wallpaper, single: Settings.wallpapers }
        Wallpaper.choose()
        open = true
        keys.forceActiveFocus()
    }
    Component.onDestruction: Wallpaper.choosing = false
    Connections { target: Wallpaper; function onChoosingChanged() { if (!Wallpaper.choosing) root.open = false } }

    function leave() { open = false; Wallpaper.choosing = false }

    function pick(value, x, y) {
        if (value == Wallpaper.selected) return
        Wallpaper.display = screen.name
        Wallpaper.from = Qt.point(x, y)
        Wallpaper.set(value)
    }
    // Square dots stay on from one picture to the next
    function take(value, x, y) { pick(value.startsWith("/") && Wallpaper.dotted ? "photo:" + value : value, x, y) }
    function step(by) {
        const next = Math.max(0, Math.min(choices.length - 1, at + by))
        const place = row.itemAtIndex(next)?.mapToItem(null, Settings.px(78), Settings.px(44))
        take(choices[next].value, place?.x ?? width / 2, place?.y ?? height)
    }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: root.leave() }

    Grow {
        id: grow
        anchors.fill: parent
        open: root.open
        ring: 0
        radius: Settings.radiusBoard
        from: Qt.rect(goal.x, root.height, goal.width, 1)
        goal: {
            const wide = Math.min(root.width - root.away * 2, Math.max(row.contentWidth, head.implicitWidth) + Settings.space3 * 2), high = content.height + Settings.space3 * 2
            return Qt.rect(Math.round((root.width - wide) / 2), root.height - high - root.away, wide, high)
        }
        onShowingChanged: if (!showing && !root.open) root.finished()

        // Nothing under it is meant when it's clicked beside a picture
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        FocusScope {
            id: keys
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                if (event.key == Qt.Key_Left) root.step(-1)
                else if (event.key == Qt.Key_Right) root.step(1)
                else if (event.key == Qt.Key_Home) root.step(-root.choices.length)
                else if (event.key == Qt.Key_End) root.step(root.choices.length)
                else if (event.key == Qt.Key_Return || event.key == Qt.Key_Enter) root.leave()
                else if (event.key == Qt.Key_Escape) { Wallpaper.display = ""; Wallpaper.putBack(root.before); root.leave() }
                else return
                event.accepted = true
            }

            Column {
                id: content
                x: Settings.space3
                y: Settings.space3
                width: parent.width - x * 2
                spacing: Settings.space3

                Item {
                    id: head
                    implicitWidth: left.implicitWidth + right.implicitWidth + Settings.space5
                    width: parent.width
                    height: Math.max(left.height, right.height)

                    Flow {
                        id: left
                        width: parent.width - right.width - Settings.space3
                        spacing: Settings.space2
                        Dropdown {
                            visible: root.displays.length > 1
                            options: [{ value: "", text: "All displays" }].concat(root.displays.map(config => ({ value: config.key, text: config.label })))
                            current: Wallpaper.target
                            onPicked: value => Wallpaper.target = value
                        }
                        Repeater {
                            model: root.dotted ? Wallpaper.signs : []
                            Button {
                                required property string modelData
                                    still: true
                                glyph: modelData
                                kind: Wallpaper.selected == "dots:" + modelData ? "main" : "quiet"
                                Accessible.name: modelData.replace(/-/g, " ")
                                onClicked: { const place = mapToItem(null, width / 2, height / 2); root.pick("dots:" + modelData, place.x, place.y); keys.forceActiveFocus() }
                            }
                        }
                        StyledText { visible: root.displays.length < 2 && !root.dotted; height: Settings.control; verticalAlignment: Text.AlignVCenter; kind: "h3";  text: "Wallpaper" }
                    }
                    Row {
                        id: right
                        anchors.right: parent.right
                        spacing: Settings.space2
                        StyledText { visible: Wallpaper.photo; height: Settings.control; text: "In square dots" }
                        Switch {
                            visible: Wallpaper.photo
                            y: Math.round((Settings.control - height) / 2)
                            on: Wallpaper.dotted
                            Accessible.name: "In square dots"
                            onToggle: { const place = mapToItem(null, width / 2, height / 2); root.pick((on ? "" : "photo:") + Wallpaper.file, place.x, place.y); keys.forceActiveFocus() }
                        }
                        Button {  kind: "quiet"; glyph: "folder"; tip: "Open the folder"; onClicked: { Quickshell.execDetached(["xdg-open", Wallpaper.folder]); root.leave() } }
                        Button {  text: "Widgets"; onClicked: Wallpaper.arrange() }
                    }
                }

                ListView {
                    id: row
                    width: parent.width
                    height: Settings.px(88) + Settings.space2 + Settings.tag
                    orientation: ListView.Horizontal
                    spacing: Settings.space3
                    clip: true
                    interactive: false
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.choices
                    currentIndex: root.at
                    highlightMoveDuration: 0
                    onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain)

                    delegate: Item {
                        id: one
                        required property var modelData
                        required property int index
                        readonly property bool on: index == root.at
                        width: Settings.px(156)
                        height: row.height
                        Accessible.role: Accessible.RadioButton
                        Accessible.name: modelData.text
                        Accessible.checked: on

                        ClippingRectangle {
                            width: parent.width
                            height: Settings.px(88)
                            radius: Settings.radiusMd
                            color: Colors.surface
                            WallpaperPicture { anchors.fill: parent; file: one.on ? Wallpaper.selected : one.modelData.value; waits: true }
                        }
                        // On a ground this light a plain one couldn't be seen
                        Rectangle { width: parent.width; height: Settings.px(88); radius: Settings.radiusMd; color: "transparent"; border.width: Settings.hairline; border.color: area.containsMouse ? Colors.text : Colors.plain.line }
                        Rectangle {
                            y: Settings.px(88) + Settings.space2
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: name.width + Settings.space2 * 2
                            height: Settings.tag
                            radius: Settings.radiusSm
                            color: one.on ? Colors.inverse : "transparent"
                            StyledText { id: name; anchors.centerIn: parent; width: Math.min(implicitWidth, one.width - Settings.space2 * 2); elide: Text.ElideRight; kind: "label"; tone: one.on ? Colors.black : Colors.plain; quiet: !one.on; text: one.modelData.text }
                        }
                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => { const place = mapToItem(null, mouse.x, mouse.y); root.take(one.modelData.value, place.x, place.y); keys.forceActiveFocus() }
                        }
                    }

                    // The wheel goes along the row
                    WheelHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        onWheel: event => {
                            const by = event.pixelDelta.x || event.pixelDelta.y ? event.pixelDelta.x || event.pixelDelta.y : (event.angleDelta.y || event.angleDelta.x) / 120 * (Settings.px(156) + row.spacing)
                            row.contentX = Math.max(0, Math.min(Math.max(0, row.contentWidth - row.width), row.contentX - by))
                        }
                    }
                }
            }
        }
    }
}
