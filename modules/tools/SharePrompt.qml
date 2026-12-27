import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets

import qs.components
import qs.config
import qs.services

Prompt {
    id: root

    property bool once: true
    property int at: 0
    readonly property var choices: Quickshell.screens.map(screen => ({ id: "screen:" + screen.name, name: Displays.current.find(config => config.name == screen.name)?.label ?? screen.name, source: screen, ratio: screen.width / screen.height }))
        .concat((Sharing.request?.windows ?? []).map(window => {
            const known = Hyprland.toplevels.values.find(one => one.address == window.address || parseInt(one.address, 16) == Number(window.address)) ?? Hyprland.toplevels.values.find(one => one.wayland?.appId == window.name && one.title == window.title)
            const size = known?.lastIpcObject?.size
            return { id: "window:" + window.id, name: Apps.findEntry(window.name)?.name ?? window.name, title: window.title, source: known?.wayland ?? null, icon: known ? Spaces.iconOf(known) : "", ratio: size ? size[0] / size[1] : 16 / 9 }
        }))
    readonly property int columns: Math.min(3, Math.max(2, choices.length))

    wide: columns == 3 ? 640 : 440
    title: "A program wants to see your screen"
    detail: "Choose what it may see."
    onCancelled: Sharing.answer("", true)
    Component.onCompleted: Spaces.refresh()
    function allow() { if (choices[at]) Sharing.answer(choices[at].id, once) }

    Scroller {
        id: view
        focus: true
        width: parent.width
        height: Math.min(grid.height, root.height - Settings.px(280))
        contentHeight: grid.height
        activeFocusOnTab: true
        Component.onCompleted: forceActiveFocus()
        Keys.onPressed: event => {
            const by = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -root.columns, [Qt.Key_Down]: root.columns }[event.key]
            if (by) { if (root.at + by >= 0 && root.at + by < root.choices.length) root.at += by; const tile = tiles.itemAt(root.at); view.contentY = Math.max(0, Math.min(tile.y, Math.max(view.contentY, tile.y + tile.height - view.height))) }
            else if (event.key == Qt.Key_Return || event.key == Qt.Key_Enter) root.allow()
            else return
            event.accepted = true
        }

        Grid {
            id: grid
            width: parent.width
            columns: root.columns
            Repeater {
                id: tiles
                model: root.choices
                Rectangle {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property bool on: index == root.at
                    width: Math.floor(grid.width / root.columns)
                    height: picture.height + label.height + Settings.space2 * 3
                    radius: Settings.radiusLg
                    color: on ? Colors.inverse : hover.hovered ? Colors.surfaceHover : "transparent"
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: modelData.name
                    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: { root.at = tile.index; view.forceActiveFocus() } onDoubleTapped: { root.at = tile.index; root.allow() } }

                    ClippingRectangle {
                        id: picture
                        x: Settings.space2
                        y: Settings.space2
                        width: parent.width - x * 2
                        height: Math.round(width * 9 / 16)
                        radius: Settings.radiusSm
                        color: Colors.control
                        ScreencopyView {
                            id: copy
                            anchors.centerIn: parent
                            width: Math.min(parent.width, parent.height * tile.modelData.ratio)
                            height: width / tile.modelData.ratio
                            captureSource: tile.modelData.source
                            live: true
                        }
                        IconImage { visible: !copy.hasContent && source != ""; anchors.centerIn: parent; implicitSize: Settings.px(32); source: tile.modelData.icon ?? "" }
                    }
                    Row {
                        id: label
                        x: Settings.space2
                        y: picture.y + picture.height + Settings.space2
                        width: parent.width - x * 2
                        spacing: Settings.space2
                        Icon { id: sign; visible: !tile.modelData.icon; anchors.verticalCenter: parent.verticalCenter; name: "desktop"; filled: tile.on; color: words.color }
                        IconImage { visible: !!tile.modelData.icon; anchors.verticalCenter: parent.verticalCenter; implicitSize: Settings.iconSize; source: tile.modelData.icon ?? "" }
                        StyledText { id: words; width: parent.width - Settings.iconSize - Settings.space2; elide: Text.ElideRight; color: tile.on ? Colors.textOnInverse : Colors.text; text: tile.modelData.title || tile.modelData.name }
                    }
                }
            }
        }
        FocusRing { shown: false }
    }
    SetRow {
        visible: Sharing.request?.remembers ?? false
        label: "Only this once"
        Switch { on: root.once; onToggle: root.once = !root.once; Accessible.name: "Only this once" }
    }
    Row {
        anchors.right: parent.right
        spacing: Settings.space2
        Button { text: "Cancel"; onClicked: root.cancelled() }
        Button { kind: "main"; text: "Share"; onClicked: root.allow() }
    }
}
