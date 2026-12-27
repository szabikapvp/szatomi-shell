pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// The workspaces with their windows, and the order they were last used in
Singleton {
    id: root

    property var recent: []
    readonly property int current: Hyprland.focusedWorkspace?.id ?? 1
    onCurrentChanged: if (current > 0) recent = [current].concat(recent.filter(id => id != current))

    // Special ones, like a hidden one, have a number below zero
    readonly property var used: Hyprland.workspaces.values.filter(workspace => workspace.id > 0 && windowsOf(workspace.id).length > 0)
    readonly property var byUse: used.slice().sort((a, b) => place(a.id) - place(b.id) || a.id - b.id)
    function place(id) { const at = recent.indexOf(id); return at < 0 ? 1000 : at }

    // { window, x, y, w, h } in the display's own coordinates, the lowest first. Empty until Hyprland has said where they are
    function windowsOf(id) {
        return Hyprland.toplevels.values
            .filter(window => window.workspace?.id == id && window.lastIpcObject?.size && window.wayland)
            .map(window => {
                const about = window.lastIpcObject, monitor = window.monitor
                return { window: window, x: about.at[0] - (monitor?.x ?? 0), y: about.at[1] - (monitor?.y ?? 0), w: about.size[0], h: about.size[1], floating: about.floating, order: about.focusHistoryID }
            })
            .sort((a, b) => a.floating - b.floating || b.order - a.order)
    }

    function nameOf(window) { return Apps.findEntry(window.wayland?.appId ?? "")?.name ?? window.wayland?.appId ?? window.title }
    function iconOf(window) { const entry = Apps.findEntry(window.wayland?.appId ?? ""); return Quickshell.iconPath(entry?.icon ?? window.wayland?.appId ?? "", "application-x-executable") }

    // Names of the Lua interface: https://wiki.hypr.land
    function go(id) { Hyprland.dispatch(`hl.dsp.focus({ workspace = ${id} })`) }
    function focus(window) { Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${window.address}" })`) }
    function send(window, id) { Hyprland.dispatch(`hl.dsp.window.move({ workspace = ${id}, window = "address:0x${window.address}", follow = false })`); refresh() }
    function close(window) { Hyprland.dispatch(`hl.dsp.window.close({ window = "address:0x${window.address}" })`) }

    function refresh() { Hyprland.refreshToplevels(); Hyprland.refreshWorkspaces() }

    // Where the windows are is only sent when asked for
    Component.onCompleted: refresh()
    Timer { id: later; interval: 50; onTriggered: Hyprland.refreshToplevels() }
    Connections {
        target: Hyprland
        function onRawEvent(event) { if (["openwindow", "closewindow", "movewindowv2", "changefloatingmode", "fullscreen", "monitoraddedv2", "monitorremovedv2", "moveworkspacev2"].includes(event.name)) later.restart() }
    }
}
