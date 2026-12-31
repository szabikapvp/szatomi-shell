import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.components
import qs.config
import qs.services

// The menus of the bar. One panel for all of them, which grows out of what was clicked and slides over to the next
PanelWindow {
    id: root

    required property var bar
    readonly property var pages: ({ time: timePage, battery: batteryPage, volume: volumePage, network: networkPage, music: musicPage, tray: trayPage })
    readonly property bool open: Panels.display == bar.display && pages[Panels.open] !== undefined
    // The page stays while the panel closes
    property string page: ""
    readonly property int away: Settings.panelGap + Settings.ring
    readonly property int edge: Settings.barGap + Settings.bar + away
    readonly property int most: height - edge - away

    // Asks Panels itself, because `open` may not have followed yet. Closing looks for the button again, it may have moved
    function update() {
        if (Panels.display == bar.display && pages[Panels.open] !== undefined) page = Panels.open
        if (page != "") from = bar.rectOf(page)
    }
    property rect from
    Connections { target: Panels; function onOpenChanged() { root.update() } function onDisplayChanged() { root.update() } }

    screen: bar.screen
    visible: grow.showing
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    // Where the panel is going, not where it passes: it starts on its button, which would lose the pointer
    mask: Region {
        x: grow.goal.x
        y: grow.goal.y
        width: root.open ? grow.goal.width : 0
        height: root.open ? grow.goal.height : 0
    }

    HyprlandFocusGrab {
        active: root.open
        windows: [root, root.bar]
        onCleared: root.left()
    }
    Connections { target: Panels; function onOutside() { root.left() } }
    function left() { if (open) Panels.close() }

    Grow {
        id: grow
        anchors.fill: parent
        open: root.open
        ring: Settings.ring
        from: root.from

        readonly property int wide: loader.item?.implicitWidth ?? 1
        readonly property int high: Math.min(root.most, loader.item?.implicitHeight ?? 1)
        goal: Qt.rect(
            Math.round(Math.max(root.away, Math.min(root.width - wide - root.away, root.from.x + root.from.width / 2 - wide / 2))),
            Settings.barOnTop ? root.edge : root.height - root.edge - high, wide, high)

        FocusScope {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: Panels.close()
            Loader {
                id: loader
                anchors.fill: parent
                focus: true
                active: grow.showing
                sourceComponent: root.pages[root.page] ?? null
                onLoaded: item.forceActiveFocus()
            }
        }
    }

    Component { id: timePage; TimeMenu { most: root.most } }
    Component { id: batteryPage; BatteryMenu {} }
    Component { id: volumePage; VolumeMenu {} }
    Component { id: networkPage; NetworkMenu {} }
    Component { id: musicPage; MusicMenu {} }
    Component { id: trayPage; TrayMenu {} }
}
