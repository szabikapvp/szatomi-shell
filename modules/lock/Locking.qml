import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

import qs.config
import qs.services
import qs.utils

// The lock itself. The desktop is covered square by square, and comes back the same way. While it comes back the
// screen is already open and can be used
Scope {
    id: root

    // "now", "idle" when nobody was there, "again" after a crash
    readonly property string how: Quickshell.env("SZATOMI_LOCK") ?? "now"
    readonly property bool moves: how == "now" && !Settings.still
    property var wallpapers: ({})
    property point from
    property string display: ""
    property bool open: false
    property bool leaving: false
    property bool asleep: how == "idle"

    Typed { id: words }
    Checker { typed: words; onOpened: root.leave() }

    FileView {
        path: Quickshell.statePath("screens.json")
        blockLoading: true
        printErrors: false
        Component.onCompleted: { try { root.wallpapers = JSON.parse(text()) } catch (error) {} }
    }

    // What was on the screen, to cover it. Without it the lock screen is just there
    Process {
        running: root.moves
        command: ["sh", "-c", `
            cd "$1" || exit; shift
            hyprctl cursorpos
            for name; do timeout 0.5 grim -t ppm -o "$name" "$name.ppm" & done; wait`, "sh", Settings.runtime].concat(Quickshell.screens.map(screen => screen.name))
        stdout: SplitParser {
            onRead: line => {
                const [x, y] = line.split(",").map(Number)
                const screen = Quickshell.screens.find(screen => x >= screen.x && x < screen.x + screen.width && y >= screen.y && y < screen.y + screen.height)
                if (!screen) return
                root.display = screen.name
                root.from = Qt.point(x - screen.x, y - screen.y)
            }
        }
        onExited: lock.locked = true
    }
    Component.onCompleted: {
        // Hyprland fades new layers in, which would show the desktop through the picture that covers it after unlocking
        Quickshell.execDetached(["hyprctl", "eval", `hl.layer_rule({ name = "szatomi-unlock", match = { namespace = "szatomi-unlock" }, no_anim = true })`])
        if (!moves) lock.locked = true
    }

    FileView { id: state; path: Settings.runtime + "/state"; blockWrites: true; printErrors: false }

    WlSessionLock {
        id: lock
        // Not when it was asked for, but once Hyprland has shown it on every display. The computer waits for this to sleep
        onSecureStateChanged: if (secure) state.setText("locked")
        WlSessionLockSurface {
            id: surface
            color: Colors.bg
            Image { anchors.fill: parent; visible: root.moves && (cover.running || !cover.shown); cache: false; source: root.moves && surface.screen ? "file://" + Settings.runtime + "/" + surface.screen.name + ".ppm" : "" }
            Squares {
                id: cover
                anchors.fill: parent
                shown: !root.moves
                from: root.display == surface.screen?.name ? root.from : Qt.point(width / 2, height / 2)
                Timer { running: root.moves; interval: 30; onTriggered: cover.shown = true }
                LockView {
                    anchors.fill: parent
                    focus: !root.asleep
                    wallpaper: root.wallpapers[surface.screen?.name] ?? "ascii"
                    typed: words
                    caps: Keyboard.caps
                }
            }
            Screensaver { anchors.fill: parent; visible: root.asleep; focus: root.asleep; onWoken: root.asleep = false }
        }
    }

    // Once the password was right, the same picture lies over the open desktop and leaves
    function leave() {
        if (Settings.still) { unlock(); Qt.callLater(Qt.quit); return }
        open = true
        patience.start()
    }
    function unlock() { state.setText("open"); lock.locked = false }
    // Only once the picture is on every display, or the desktop would show for a moment before it
    property int covered: 0
    function drawn() { if (++covered >= Quickshell.screens.length) uncover() }
    function uncover() { if (leaving) return; unlock(); leaving = true }
    // A display that sleeps never draws it, and a right password always opens
    Timer { id: patience; interval: 1000; onTriggered: root.uncover() }

    Variants {
        model: root.open ? Quickshell.screens : []
        PanelWindow {
            id: picture
            required property var modelData
            screen: modelData
            // Its first frame is the one that covers, so it waits until everything is in it
            visible: view.ready
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            anchors { left: true; right: true; top: true; bottom: true }
            WlrLayershell.namespace: "szatomi-unlock"
            WlrLayershell.layer: WlrLayer.Overlay
            mask: Region {}
            Connections {
                id: first
                property int frames: 0
                target: view.Window.window
                // Hyprland shows a frame only once the graphics chip is done with it, but unlocks at once. A second frame
                // is only drawn after the first was shown
                function onFrameSwapped() { if (++frames == 1) target.update(); else { first.enabled = false; root.drawn() } }
            }
            Squares {
                anchors.fill: parent
                shown: !root.leaving
                from: view.center
                onSettled: if (!shown) Qt.quit()
                LockView { id: view; anchors.fill: parent; wallpaper: root.wallpapers[picture.modelData.name] ?? "ascii"; typed: words }
            }
        }
    }
}
