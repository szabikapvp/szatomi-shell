//@ pragma ShellId szatomi
//@ pragma IconTheme Adwaita
//@ pragma UseQApplication

import QtQuick
import Quickshell
import Quickshell.Hyprland

import qs.config
import qs.services
import "modules/apps"
import "modules/bar"
import "modules/barmenu"
import "modules/controlcenter"
import "modules/firststart"
import "modules/settings"
import "modules/lock"
import "modules/tools"
import "modules/wallpaper"

ShellRoot {
    id: shell

    // Services nobody else asks for, which have to run from the start
    readonly property var started: [Look.rules, Notifications.unseen, Popups.shown, Shortcuts.wanted, Clipboard.entries, Passwords.flow, Sharing.active, Scene.phase, Devices.known, Locker.locked, Idle.awake]
    Component.onCompleted: Autostart.run()

    readonly property var barScreens: Quickshell.screens.filter(screen => Settings.barEverywhere || screen.name == Displays.mainScreen?.name)

    LazyLoader { active: Power.test; source: "tests/ipc.qml" }

    Variants { id: wallpapers; model: Quickshell.screens; Background {} }
    Startup { id: startup; wallpaper: wallpapers.instances.length > 0 && wallpapers.instances.every(one => one.ready) }
    Variants { model: Scene.phase == "" ? [] : Quickshell.screens; ScreenSquares {} }

    // The bar of each display, by its name
    property var bars: ({})

    Variants {
        model: Quickshell.screens
        ControlCenter { bar: shell.barScreens.includes(modelData) ? shell.bars[modelData.name] ?? null : null }
    }

    Variants {
        model: shell.barScreens
        Scope {
            id: place
            required property var modelData
            Bar { id: bar; modelData: place.modelData }
            BarMenu { bar: bar }
            Component.onCompleted: shell.bars = Object.assign({}, shell.bars, { [modelData.name]: bar })
        }
    }

    Variants {
        model: Quickshell.screens
        PopupPiece { barred: shell.barScreens.includes(modelData) }
    }

    // SETTINGS

    LazyLoader {
        id: settings
        property string page: "theme"
        SettingsWindow { page: settings.page; onFinished: settings.active = false }
    }
    function openSettings(page) {
        if (settings.active) { settings.item.show(page); return }
        settings.page = Settings.schema.pages.some(one => one.id == page) ? page : "theme"
        settings.active = true
    }
    Connections {
        target: Panels
        function onSettings(page) { shell.openSettings(page) }
    }
    Variants {
        model: Displays.pending ? Quickshell.screens.filter(screen => screen.name == Displays.mainScreen?.name) : []
        KeepDisplays {}
    }
    Variants {
        model: Displays.identifying && Quickshell.screens.length > 1 ? Quickshell.screens : []
        DisplayName {}
    }

    // SMALL APPS

    component App: LazyLoader { function call() { if (active) item.call(); else active = true } }
    App { id: music; MusicWindow { onFinished: music.active = false } }
    App { id: timer; TimerWindow { onFinished: timer.active = false } }
    App { id: clicker; ClickerWindow { onFinished: clicker.active = false } }
    Connections { target: AutoClicker; function onAttentionNeeded() { if (!clicker.active) clicker.active = true } }
    Variants { model: AutoClicker.picking ? Quickshell.screens : []; ClickPicker {} }
    LazyLoader { id: notes; NotesPanel { onFinished: notes.active = false } }

    LazyLoader { id: selector; WallpaperRow { onFinished: selector.active = false } }

    // New here: once the desktop has appeared
    LazyLoader { id: first; FirstStart { onFinished: first.active = false } }
    Timer { running: !Settings.firstStartDone && startup.over; interval: 600; onTriggered: first.active = true }

    // TOOLS

    Variants {
        model: ["shot", "record"].includes(Capture.shown) ? Quickshell.screens.filter(screen => Capture.displays.includes(screen.name)) : []
        Selector {}
    }
    Variants {
        model: Capture.shown == "color" ? Quickshell.screens.filter(screen => Capture.displays.includes(screen.name)) : []
        ColorPicker {}
    }
    LazyLoader { active: Capture.waiting != null; Corner {} }
    Connections {
        target: Capture
        function onDraw(file) { editor.file = file; editor.active = true }
    }
    LazyLoader {
        id: editor
        property string file: ""
        Drawing { file: editor.file; onFinished: editor.active = false }
    }

    LazyLoader {
        id: switcher
        property bool back: false
        Switcher { backwards: switcher.back; onFinished: switcher.active = false }
    }
    LazyLoader {
        id: clipboard
        property string page: "clipboard"
        ClipboardPanel { page: clipboard.page; onFinished: clipboard.active = false }
    }
    Variants { model: Idle.screensaver ? Quickshell.screens : []; ScreensaverWindow {} }
    LazyLoader { id: power; PowerMenu { onFinished: power.active = false } }
    // Locked with its shortcut while the menu is open, it wouldn't be wanted afterwards
    Connections { target: Locker; function onLockedChanged() { if (Locker.locked) power.active = false } }
    LazyLoader { active: Passwords.flow != null; PasswordPrompt {} }
    LazyLoader { active: Sharing.request != null; SharePrompt {} }
    LazyLoader { id: overview; Overview { onFinished: overview.active = false } }

    Connections {
        target: Shortcuts
        function onTriggered(action) {
            const display = Hyprland.focusedMonitor?.name ?? Displays.mainScreen?.name ?? ""
            if (action == "controlcenter") Panels.toggle("control", display)
            else if (action == "screenshot") Capture.start("shot")
            else if (action == "record") { if (Recorder.running) Recorder.stop(); else Capture.start("record") }
            else if (action == "colorpicker") Capture.start("color")
            else if (action == "workspaces") { if (switcher.active) switcher.item.step(1); else switcher.active = true }
            else if (action == "clipboard" || action == "emoji") {
                if (clipboard.active) clipboard.item.leave()
                else { clipboard.page = action; clipboard.active = true }
            }
            else if (action == "music") music.call()
            else if (action == "timer") timer.call()
            else if (action == "autoclicker") clicker.call()
            else if (action == "note") { if (notes.active) notes.item.leave(); else notes.active = true }
            else if (action == "wallpaper") { if (selector.active) selector.item.leave(); else selector.active = true }
            else if (action == "firststart") first.active = true
            else if (action == "lock") Locker.lock(false)
            else if (action == "power") power.active = !power.active
            else if (action == "overview") overview.active = !overview.active
            else if (action == "settings") shell.openSettings("")
            else if (Settings.schema.pages.some(one => one.id == action) && action != "wallpaper" && action != "power" && action != "lock") shell.openSettings(action)
            else if (action == "notification" && Notifications.line) Notifications.focused = true
        }
    }
}
