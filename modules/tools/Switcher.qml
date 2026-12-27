import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets

import qs.components
import qs.config
import qs.services

// Alt Tab: a live picture of every workspace with windows, the last used ones first. Letting go of the key goes there
PanelWindow {
    id: root

    property bool backwards: false
    // Fixed when it opens, so the pictures don't jump around
    property var ids: []
    property int at: 0
    readonly property int perRow: 5
    // Smaller on a display that five don't fit on
    readonly property int most: Math.min(perRow, ids.length)
    readonly property int picture: Math.min(Settings.px(320), Math.floor((screen.width - Settings.space5 * 2 - Settings.space1 * 2) / Math.max(1, most)) - Settings.space1 * 2)

    signal finished()

    screen: Quickshell.screens.find(screen => screen.name == Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    implicitWidth: grid.width + Settings.space1 * 2
    implicitHeight: grid.height + Settings.space1 * 2

    Component.onCompleted: {
        Spaces.refresh()
        const first = Spaces.byUse.map(workspace => workspace.id)
        ids = first.includes(Spaces.current) ? first : [Spaces.current].concat(first)
        at = ids.length < 2 ? 0 : backwards ? ids.length - 1 : 1
        keys.forceActiveFocus()
    }

    function step(by) { if (ids.length > 0) at = (at + by + ids.length) % ids.length }
    function go() { if (ids[at] != Spaces.current) Spaces.go(ids[at]); finished() }

    Item {
        id: keys
        focus: true
        Keys.onPressed: event => {
            if (event.key == Qt.Key_Tab || event.key == Qt.Key_Right) root.step(1)
            else if (event.key == Qt.Key_Backtab || event.key == Qt.Key_Left) root.step(-1)
            else if (event.key == Qt.Key_Down) root.at = Math.min(root.ids.length - 1, root.at + root.perRow)
            else if (event.key == Qt.Key_Up) root.at = Math.max(0, root.at - root.perRow)
            else if (event.key == Qt.Key_Return || event.key == Qt.Key_Enter) root.go()
            else if (event.key == Qt.Key_Escape) root.finished()
            else return
            event.accepted = true
        }
        Keys.onReleased: event => {
            if (![Qt.Key_Alt, Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_Control].includes(event.key)) return
            root.go()
            event.accepted = true
        }
    }

    Rectangle { anchors.fill: parent; radius: Settings.radiusBox; color: Colors.bg }

    Grid {
        id: grid
        anchors.centerIn: parent
        columns: root.perRow
        Repeater {
            model: root.ids
            Rectangle {
                id: one
                required property int modelData
                required property int index
                readonly property bool on: index == root.at
                width: root.picture + Settings.space1 * 2
                height: shot.height + icons.height + Settings.space1 * 2 + Settings.space2
                radius: Settings.radiusLg
                color: on ? Colors.inverse : "transparent"
                Accessible.role: Accessible.ListItem
                Accessible.name: "Workspace " + modelData

                WorkspacePicture { id: shot; x: Settings.space1; y: Settings.space1; width: root.picture; workspace: one.modelData }
                Row {
                    id: icons
                    x: Settings.space1 * 2
                    y: shot.y + shot.height + Settings.space1
                    height: Settings.px(16)
                    spacing: Settings.px(6)
                    Repeater {
                        model: [...new Set(Spaces.windowsOf(one.modelData).map(place => Spaces.iconOf(place.window)))]
                        IconImage { required property string modelData; implicitSize: Settings.px(16); source: modelData }
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.at = one.index; root.go() } }
            }
        }
    }
}
