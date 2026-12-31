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
    property string kind: "screen"
    property int at: 0
    readonly property int columns: 3
    readonly property var screens: Quickshell.screens.map(screen => ({ id: "screen:" + screen.name, name: Displays.current.find(config => config.name == screen.name)?.label ?? screen.name, source: screen, ratio: screen.width / screen.height, sign: "desktop" }))
    // Hidden ones, like for a program that is put aside, stay out
    readonly property var workspaces: (Sharing.request?.workspaces ?? []).map(({ id, name }) => {
        const known = Hyprland.workspaces.values.find(one => one.name == name)
        return { id: "workspace-id:" + id, name: isNaN(name) ? name : "Workspace " + name, workspace: known?.id ?? 0, sign: "layer" }
    }).filter(one => one.workspace != 0 && !one.name.startsWith("special")).sort((a, b) => a.workspace - b.workspace)
    readonly property var windows: (Sharing.request?.windows ?? []).map(window => {
        const known = Hyprland.toplevels.values.find(one => one.address == window.address || parseInt(one.address, 16) == Number(window.address)) ?? Hyprland.toplevels.values.find(one => one.wayland?.appId == window.name && one.title == window.title)
        const size = known?.lastIpcObject?.size
        return { id: "window:" + window.id, name: Apps.findEntry(window.name)?.name ?? window.name, title: window.title, source: known?.wayland ?? null, icon: known ? Spaces.iconOf(known) : "", ratio: size ? size[0] / size[1] : 16 / 9 }
    })
    readonly property var kinds: [{ value: "screen", text: "Screen", all: screens }, { value: "workspace", text: "Workspace", all: workspaces }, { value: "window", text: "Window", all: windows }].filter(one => one.all.length > 0)
    readonly property var choices: kinds.find(one => one.value == kind)?.all ?? []
    // As many rows as the longest view needs, so nothing moves when another one is chosen
    readonly property int rows: Math.ceil(Math.max(...kinds.map(one => one.all.length)) / columns)

    wide: 640
    title: "A program wants to see your screen"
    detail: "Choose what it may see."
    onCancelled: Sharing.answer("", true)
    Component.onCompleted: { Spaces.refresh(); at = here }
    // Where you are, as far as that can be said
    readonly property int here: Math.max(0, choices.findIndex(one => one.workspace ? one.workspace == Spaces.current : one.id == "screen:" + Hyprland.focusedMonitor?.name))
    function show(next) {
        kind = next
        at = here
        view.contentY = 0
    }
    function allow() { if (choices[at]) Sharing.answer(choices[at].id, once) }

    Options { options: root.kinds; current: root.kind; onPicked: value => root.show(value); Accessible.name: "What to share" }

    Scroller {
        id: view
        focus: true
        width: parent.width
        readonly property int row: tiles.count > 0 ? tiles.itemAt(0).height : 0
        height: Math.min((root.rows > 2 ? 2.5 : root.rows) * row, root.height - Settings.px(320))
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
                            readonly property real ratio: tile.modelData.ratio ?? 1
                            width: Math.min(parent.width, parent.height * ratio)
                            height: width / ratio
                            captureSource: tile.modelData.source ?? null
                            live: true
                        }
                        Loader {
                            anchors.centerIn: parent
                            active: !!tile.modelData.workspace
                            sourceComponent: WorkspacePicture { radius: 0; width: Math.min(picture.width, Math.round(picture.height * screenWidth / screenHeight)); workspace: tile.modelData.workspace }
                        }
                        IconImage { visible: !copy.hasContent && source != ""; anchors.centerIn: parent; implicitSize: Settings.px(32); source: tile.modelData.icon ?? "" }
                    }
                    Row {
                        id: label
                        x: Settings.space2
                        y: picture.y + picture.height + Settings.space2
                        width: parent.width - x * 2
                        spacing: Settings.space2
                        Icon { id: sign; visible: !tile.modelData.icon; anchors.verticalCenter: parent.verticalCenter; name: tile.modelData.sign ?? "desktop"; filled: tile.on; color: words.color }
                        IconImage { visible: !!tile.modelData.icon; anchors.verticalCenter: parent.verticalCenter; implicitSize: Settings.iconSize; source: tile.modelData.icon ?? "" }
                        StyledText { id: words; width: parent.width - Settings.iconSize - Settings.space2; elide: Text.ElideRight; color: tile.on ? Colors.textOnInverse : Colors.text; text: tile.modelData.title || tile.modelData.name }
                    }
                }
            }
        }
        FocusRing { shown: false }
    }
    SetRow {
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
