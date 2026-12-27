pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

import qs.config

// Asks before closing a window. While Settings.closeConfirm is on, the shell takes over Hyprland's close binds:
// the first press outlines the active window, a second one while it's outlined closes it. Hyprland's config keeps
// its own close bind, so closing works without the shell, and it's handed back when the setting goes off or the
// shell quits. A config reload brings the config's bind back, so it's taken over again after every one
Singleton {
    id: root

    // The outlined window as hyprctl describes it, with its address, place and size. Kept after the outline goes,
    // so it fades out in place
    property var target: null
    // The outline is up, and another press closes target
    property bool warning: false

    readonly property bool enabled: Settings.closeConfirm
    onEnabledChanged: {
        warning = false
        Qt.callLater(apply)
    }

    // Combos that close the active window: the config's, or the ones a previous run of the shell took over
    readonly property var combos: Shortcuts.binds
        .filter(bind => bind.submap == "" && (bind.dispatcher == "HL.Dispatcher(close)" || bind.description == "quickshell:closewindow"))
        .map(bind => Shortcuts.comboOf(bind))
    onCombosChanged: Qt.callLater(apply)

    // The binds may have been read before this existed
    Component.onCompleted: Qt.callLater(apply)
    Component.onDestruction: if (enabled) bindAll("hl.dsp.window.close()")

    GlobalShortcut {
        appid: "quickshell"
        name: "closewindow"
        onPressed: activeReader.running = true
    }

    // Asked on every press, since the shell only learns the active window from focus changes, none of which may
    // have come since it started
    Process {
        id: activeReader

        command: ["hyprctl", "activewindow", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let active
                try {
                    active = JSON.parse(text)
                } catch (error) {
                    return
                }
                root.press(active?.address ? active : null)
            }
        }
    }

    Timer {
        id: timeout
        interval: Settings.closeConfirmTimeout
        onTriggered: root.warning = false
    }

    // Moving to another window takes the warning back, so the next press warns about that one
    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name == "activewindowv2" && root.warning && !root.same(event.data, root.target.address)) root.warning = false
        }
    }

    function press(active) {
        if (warning && active && same(active.address, target.address)) {
            warning = false
            Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.window.close()"])
            return
        }
        if (active) target = active
        warning = active !== null
        timeout.restart()
    }

    // Events write addresses without the 0x hyprctl puts in front
    function same(a, b) {
        return a.replace(/^0x/, "") == b.replace(/^0x/, "")
    }

    function apply() {
        bindAll(enabled ? `hl.dsp.global("quickshell:closewindow"), { description = "quickshell:closewindow" }` : "hl.dsp.window.close()")
    }

    // One hyprctl call for every combo, each unbound first so it doesn't end up with two binds
    function bindAll(action) {
        if (combos.length == 0) return
        const lua = combos.map(combo => `hl.unbind(${JSON.stringify(combo)}) hl.bind(${JSON.stringify(combo)}, ${action})`)
        Quickshell.execDetached(["hyprctl", "eval", lua.join("\n")])
    }
}
