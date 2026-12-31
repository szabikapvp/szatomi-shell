pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

import qs.values
import "SettingsSchema.js" as Schema

// What the user can change, over the guidebook's stock values, and the sizes and times that follow from it.
// Settings are described in SettingsSchema.js. Read them here by name, change them with set() and reset()
QtObject {
    id: root

    // SETTINGS

    readonly property bool dark: value("dark")
    readonly property string accent: value("accent")
    readonly property bool themeApps: value("themeApps")
    readonly property int scale: value("scale")
    readonly property int textScale: value("textScale")
    readonly property string corners: value("corners")
    readonly property bool dimWindows: value("dimWindows")
    readonly property bool titleBars: value("titleBars")
    readonly property int pointerSize: value("pointerSize")

    readonly property string wallpaper: value("wallpaper")
    readonly property var wallpapers: value("wallpapers")
    readonly property string wallpaperFolder: expand(value("wallpaperFolder"))
    readonly property var wallpaperWidgets: value("wallpaperWidgets")

    readonly property string mainDisplay: value("mainDisplay")
    readonly property int brightnessMin: value("brightnessMin")

    readonly property bool barOnTop: value("barPosition") == "top"
    readonly property bool barFloating: value("barFloating")
    readonly property bool barEverywhere: value("barEverywhere")
    readonly property bool barMusic: value("barMusic")
    readonly property bool barTray: value("barTray")
    readonly property bool barWifi: value("barWifi")
    readonly property bool barBluetooth: value("barBluetooth")
    readonly property bool barVolume: value("barVolume")
    readonly property bool barBattery: value("barBattery")
    readonly property bool barLanguage: value("barLanguage")
    readonly property bool barDate: value("barDate")

    readonly property int controlCenterColumns: value("controlCenterColumns")
    readonly property var servers: value("servers")

    readonly property bool launcherSuggestions: value("launcherSuggestions")
    readonly property bool launcherFiles: value("launcherFiles")
    readonly property string projectFolder: expand(value("projectFolder"))
    readonly property bool assistant: value("assistant")
    readonly property string assistantModel: value("assistantModel")

    readonly property string animationSpeed: value("animationSpeed")
    readonly property bool lessMotion: value("lessMotion")

    readonly property bool doNotDisturb: value("doNotDisturb")
    readonly property var mutedApps: value("mutedApps")
    readonly property bool sounds: value("sounds")

    readonly property int idleScreensaver: value("idleScreensaver")
    readonly property int idleLock: value("idleLock")
    readonly property int idleDisplay: value("idleDisplay")
    readonly property int idleSleep: value("idleSleep")
    readonly property bool lidSleep: value("lidSleep")
    readonly property bool startupPicture: value("startupPicture")

    readonly property string musicFolder: expand(value("musicFolder"))

    readonly property string keyboardLayout: value("keyboardLayout")
    readonly property int pointerSpeed: value("pointerSpeed")
    readonly property bool pointerAcceleration: value("pointerAcceleration")
    readonly property bool naturalScroll: value("naturalScroll")
    readonly property bool tapToClick: value("tapToClick")

    readonly property string timeFormat: value("timeFormat")
    readonly property string dateFormat: value("dateFormat")
    readonly property int firstWeekday: value("firstWeekday")

    readonly property var autostart: value("autostart")

    readonly property bool updateChecks: value("updateChecks")
    readonly property bool firstStartDone: value("firstStartDone")

    // SIZES

    // Every size is the guidebook's at 100% and goes through px(), so everything grows and shrinks together
    readonly property real scaleFactor: scale / 100
    readonly property real textFactor: scaleFactor * textScale / 100

    readonly property int space1: px(Szatomi.space1)
    readonly property int space2: px(Szatomi.space2)
    readonly property int space3: px(Szatomi.space3)
    readonly property int space4: px(Szatomi.space4)
    readonly property int space5: px(Szatomi.space5)
    readonly property int space6: px(Szatomi.space6)

    // Heights are a line of text and what's around it, so larger text makes them higher
    readonly property int control: line("action") + px(Szatomi.padYMd) * 2
    readonly property int controlSmall: line("action") + px(Szatomi.padYSm) * 2
    readonly property int row: control
    // A row with an explanation under its name, or a person in it
    readonly property int rowTall: line("bodySm") + line("label") + px(10)
    readonly property int tag: line("label") + px(Szatomi.padYXs) * 2
    readonly property int padding: px(Szatomi.padXMd)
    // Icons beside text grow with it
    readonly property int iconSize: Math.round(16 * textFactor)
    readonly property int iconSizeTitle: Math.round(18 * textFactor)
    readonly property int iconSizeAlone: px(24)

    // The text inside needs more room when it is larger, about half as much
    readonly property int cell: px(Szatomi.cell * (1 + (textScale - 100) / 200))
    readonly property int bar: Math.max(px(Szatomi.bar), control + px(8))
    readonly property int ring: px(Szatomi.panelRing)
    // Between a panel and the bar or the edge of the screen, the same for all of them. A ring lies outside of it
    readonly property int panelGap: space3 - ring
    // Real pixels, because Hyprland's gaps are too
    readonly property int windowGap: Szatomi.windowGap
    readonly property int windowRadius: Szatomi.radiusWindow
    // A floating bar is like a window: as far from the edge, with the same corners
    readonly property int barGap: barFloating ? windowGap : 0
    readonly property int hairline: Math.max(1, Math.floor(scaleFactor))
    readonly property int focusRing: px(2)

    // CORNERS

    readonly property real cornerFactor: ({ small: 0.5, normal: 1, large: 1.3 })[corners]

    readonly property int radiusMark: px(Szatomi.radiusMark)
    readonly property int radiusSm: corner(Szatomi.radiusSm)
    readonly property int radiusMd: corner(Szatomi.radiusMd)
    readonly property int radiusRow: corner(Szatomi.radiusRow)
    readonly property int radiusLg: corner(Szatomi.radiusLg)
    readonly property int radiusFloat: corner(Szatomi.radiusFloat)
    readonly property int radiusBox: corner(Szatomi.radiusBox)
    // The red square of the control center
    readonly property int radiusBarButton: corner(4)
    // Counted from the inside out: the box and the space around it
    readonly property int radiusBoard: radiusBox + space3

    function corner(size) {
        return Math.max(px(Math.min(size, 4)), px(size * cornerFactor))
    }

    // Corners of a shape inside another one: the outer corner minus the gap, or its own once the gap is as large
    function inner(outer, gap, own) {
        return gap >= outer ? own : Math.max(px(4), outer - gap)
    }

    // TEXT

    readonly property var kinds: ({
        display: { font: Szatomi.textDisplay, line: 53 },
        h1: { font: Szatomi.textH1, line: 38 },
        h2: { font: Szatomi.textH2, line: 32 },
        h3: { font: Szatomi.textH3, line: 22 },
        body: { font: Szatomi.textBody, line: 24 },
        bodySm: { font: Szatomi.textBodySm, line: 18 },
        action: { font: Szatomi.textAction, line: 18 },
        time: { font: Szatomi.textTime, line: 18 },
        label: { font: Szatomi.textLabel, line: 16 },
        num: { font: Szatomi.textNum, line: 44 },
        // Only on the lock screen
        clock: { font: Qt.font({ family: "Geist", pixelSize: 168, weight: 500, letterSpacing: -10 }), line: 130 },
        numLg: { font: Szatomi.textNumLg, line: 66 },
        numXl: { font: Szatomi.textNumXl, line: 80 },
        mono: { font: Szatomi.textMono, line: 18 },
        monoSm: { font: Szatomi.textMonoSm, line: 16 }
    })

    function line(kind) {
        return Math.round(kinds[kind].line * textFactor)
    }

    // MOVEMENT

    // Nothing moves in power saver mode, and with less movement things only fade
    readonly property bool powerSaver: PowerProfiles.profile == PowerProfile.PowerSaver
    readonly property bool still: powerSaver || lessMotion
    readonly property bool fades: lessMotion && !powerSaver
    readonly property real motionFactor: ({ slow: 1.5, normal: 1, fast: 0.67 })[animationSpeed]
    readonly property int colorTime: powerSaver ? 0 : Math.round(Szatomi.motionColor * motionFactor)
    readonly property int squaresTime: Math.round(575 * motionFactor)
    readonly property int fadeTime: fades ? Szatomi.motionReduced : 0

    readonly property var springs: ({
        small: Szatomi.spring,
        smallClose: Szatomi.springClose,
        panel: Szatomi.springPanel,
        panelClose: Szatomi.springPanelClose,
        bounce: Szatomi.springBounce,
        toss: Szatomi.springThrow
    })

    // The path of a spring that doesn't bounce, as a curve for Behaviors. It is over in 1.273 times its response
    readonly property var springCurve: {
        const w = 2 * Math.PI * 1.273
        const at = t => (1 - (1 + w * t) * Math.exp(-w * t)) / (1 - (1 + w) * Math.exp(-w))
        const speed = t => w * w * t * Math.exp(-w * t)
        const parts = 8
        const curve = []
        for (let i = 0; i < parts; i++) {
            const a = i / parts, b = (i + 1) / parts, third = (b - a) / 3
            curve.push(a + third, at(a) + speed(a) * third, b - third, at(b) - speed(b) * third, b, i == parts - 1 ? 1 : at(b))
        }
        return curve
    }

    // SHELL VALUES

    readonly property list<string> terminal: ["kitty", "-e"]
    readonly property string home: Quickshell.env("HOME")
    // For what is only true while this desktop runs. Two desktops at once don't get in each other's way
    readonly property string runtime: `${Quickshell.env("XDG_RUNTIME_DIR")}/szatomi-${(Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "0").split("_").pop()}`
    // A finger or mouse has to move this far before it drags
    readonly property int dragDistance: px(4)
    readonly property int holdBoxTime: 500
    readonly property int powerHoldTime: Szatomi.timeHold
    readonly property int searchFrom: 20
    readonly property int backSwipeThreshold: 120
    readonly property int backSwipeResetDelay: 300
    readonly property int shortcutRecordTimeout: 10000
    readonly property int bluetoothScanDuration: 20000
    readonly property int bluetoothAgentRestartDelay: 3000
    readonly property int wifiRescanDelay: 1500
    readonly property int batteryLow: 15
    readonly property int batteryCritical: 5
    readonly property int processorHot: 85
    readonly property int graphicsHot: 95
    readonly property int statusInterval: 2000

    // DISPLAYS

    readonly property int displayConfirmTimeout: 15000
    // Scales that would leave a display shorter than this aren't offered
    readonly property int displayMinLogicalHeight: 600
    readonly property int displaySettleDelay: 1500
    // Gap between turning mirrors off and on, since Hyprland drops both done at once
    readonly property int displayMirrorDelay: 300

    // AUTOCLICKER

    readonly property real autoClickerMinCps: 0.1
    readonly property real autoClickerMaxCps: 1000
    readonly property real autoClickerDefaultCps: 10
    readonly property int autoClickerStatusInterval: 500

    // MUSIC

    // Everything Qt's FFmpeg backend plays
    readonly property list<string> musicExtensions: ["mp3", "flac", "opus", "ogg", "oga", "m4a", "mp4", "aac", "alac", "wav", "wv",
        "aif", "aiff", "ape", "wma", "mka", "webm", "mpc", "tta", "spx", "dsf", "caf"]
    // Going back past this far into a song starts it over instead of going to the previous one
    readonly property int musicRestartThreshold: 3000

    // STORING

    readonly property var schema: ({ entries: Schema.entries, find: Schema.find, pages: Schema.pages })

    readonly property FileView saving: FileView {
        id: file

        path: Quickshell.statePath("config.json")
        blockLoading: true
        printErrors: false
        // Other processes of the shell, like the lock screen, follow changes
        watchChanges: true
        onFileChanged: reload()
        // Deferred, since writing right away drops further changes made in the same tick
        onAdapterUpdated: Qt.callLater(file.writeAdapter)

        adapter: JsonAdapter {
            id: saved
            property int version: 0
            property var values: ({})
        }
    }

    // The settings of the shell from before the guidebook. Never written to, so the old shell still works with them
    readonly property FileView oldStore: FileView {
        id: oldFile
        path: Quickshell.statePath("settings.json")
        blockLoading: true
        printErrors: false
    }

    // Reading the text loads it right away. It is queued otherwise, and the shell would start with stock values and jump
    Component.onCompleted: {
        file.text()
        if (saved.version == 0) migrate()
    }

    // Keeps the wallpapers, folders and changed shortcuts of the old shell. The rest starts out stock
    function migrate() {
        const kept = ["wallpaper", "wallpapers", "wallpaperFolder", "musicFolder", "mainDisplay", "naturalScroll"]
        const values = Object.assign({}, saved.values)
        let old = {}
        try { old = JSON.parse(oldFile.text()).overrides ?? {} } catch (error) {}
        for (const key in old) {
            const entry = Schema.find(key)
            if (!entry || !(kept.includes(key) || key.startsWith("shortcut"))) continue
            const safe = Schema.sanitize(entry, old[key])
            if (safe !== undefined) values[key] = safe
        }
        // The old player's stock folder, which isn't the new one's
        if (oldFile.text() != "" && !values.musicFolder) values.musicFolder = "~/Music/player"
        if (oldFile.text() != "") values.firstStartDone = true
        saved.values = values
        saved.version = 1
    }

    // The saved value if there's a usable one, otherwise the stock value
    function value(key) {
        const entry = Schema.find(key)
        const own = saved.values?.[key]
        if (own === undefined) return entry.value
        return Schema.sanitize(entry, own) ?? entry.value
    }

    // Changes that something happens around, by key: a function that gets the change and makes it at the right moment
    property var around: ({})
    function set(key, newValue) {
        if (around[key] && newValue !== value(key)) { around[key](() => store(key, newValue)); return true }
        return store(key, newValue)
    }

    function store(key, newValue) {
        const entry = Schema.find(key)
        const safe = entry ? Schema.sanitize(entry, newValue) : undefined
        if (safe === undefined) return false
        const values = Object.assign({}, saved.values)
        // Only changes are saved, so a setting put back to its stock value counts as unchanged
        if (JSON.stringify(safe) === JSON.stringify(entry.value)) delete values[key]
        else values[key] = safe
        saved.values = values
        return true
    }

    function reset(key) {
        set(key, Schema.find(key).value)
    }

    function isChanged(key) {
        return JSON.stringify(value(key)) !== JSON.stringify(Schema.find(key).value)
    }

    // The width of something that holds words, so it grows with the text too
    function wide(size) { return Math.round(px(size) * textScale / 100) }
    function px(size) {
        return Math.round(size * scaleFactor)
    }

    // Square dots and lines have to land on whole pixels and never vanish
    function dot(size) {
        return Math.max(1, Math.round(size * scaleFactor))
    }

    function expand(path) {
        return path.replace(/^~(?=\/|$)/, home)
    }
}
