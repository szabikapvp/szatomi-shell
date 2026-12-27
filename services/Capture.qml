pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

import qs.config

// Screenshots, choosing what to record, and the color picker. All of them start with a picture of every display, so the
// screen stands still while something is chosen, and what is chosen is cut out of exactly that picture
Singleton {
    id: root

    // "shot", "record", "color", or "" when nothing is chosen
    property string kind: ""
    property string mode: "area"
    property bool ready: false
    // What is on the screen now. One value, so no tool is there for a moment while the others change
    readonly property string shown: ready ? kind : ""
    // Whatever was open would keep the pointer. It's in the picture, so it can close
    onShownChanged: if (shown != "") Panels.close()
    property int stamp: 0
    // The display with the keyboard and the toolbar
    property string display: ""
    // The windows that can be seen, the upper ones first: { display, x, y, w, h }
    property var windows: []
    // Displays that gave a picture. One that sleeps doesn't
    property var displays: []
    property bool readsText: false
    property bool readsCodes: false
    readonly property string folder: Quickshell.cachePath("shots")
    // Used when the keyboard starts without an area
    property rect last: Qt.rect(0, 0, 0, 0)

    // What waits in the corner: { file, display } for a picture, { text, title, display } for what was read
    property var waiting: null
    signal draw(string file)

    readonly property var modes: [
        { id: "area", glyph: "crop", name: "Area" },
        { id: "window", glyph: "window", name: "Window" },
        { id: "display", glyph: "desktop", name: "Display" },
        { id: "text", glyph: "scan-text", name: "Copy text", shown: kind == "shot" && readsText },
        { id: "code", glyph: "qr-code", name: "Read a QR code", shown: kind == "shot" && readsCodes }
    ].filter(mode => mode.shown ?? true)

    function picture(display) { return `${Quickshell.env("XDG_RUNTIME_DIR")}/szatomi-screen-${display}.ppm` }

    function start(what) {
        if (kind != "") { cancel(); return }
        if (freezer.running) return
        // The last one leaves first, so it isn't in the picture
        const early = waiting != null
        root.waiting = null
        root.mode = "area"
        root.kind = what
        root.display = Hyprland.focusedMonitor?.name ?? Quickshell.screens[0].name
        root.ready = false
        freezer.command = ["sh", "-c", `
            # A display that sleeps never answers
            for display; do timeout 1 grim -t ppm -o "$display" "$XDG_RUNTIME_DIR/szatomi-screen-$display.ppm" & done; wait
            for display; do [ -s "$XDG_RUNTIME_DIR/szatomi-screen-$display.ppm" ] && echo "display $display"; done
            command -v tesseract > /dev/null && echo text; command -v zbarimg > /dev/null && echo code
            echo; hyprctl clients -j`, "sh"].concat(Quickshell.screens.map(screen => screen.name))
        if (early) settle.restart(); else freezer.running = true
    }

    Timer { id: settle; interval: 60; onTriggered: if (root.kind != "") freezer.running = true }

    function cancel() {
        root.kind = ""
        root.ready = false
        cleaner.running = true
    }

    Process {
        id: freezer
        stdout: StdioCollector {
            onStreamFinished: {
                const at = text.indexOf("\n[")
                const can = text.slice(0, at)
                root.displays = can.split("\n").filter(line => line.startsWith("display ")).map(line => line.slice(8))
                root.readsText = can.split("\n").includes("text")
                root.readsCodes = can.split("\n").includes("code")
                let clients = []
                try { clients = JSON.parse(text.slice(at)) } catch (error) {}
                const seen = {}
                for (const monitor of Hyprland.monitors.values) seen[monitor.id] = { monitor: monitor, workspace: monitor.activeWorkspace?.id }
                root.windows = clients
                    .filter(client => client.mapped && !client.hidden && (client.workspace.id == seen[client.monitor]?.workspace || client.pinned))
                    .sort((a, b) => b.floating - a.floating || a.focusHistoryID - b.focusHistoryID)
                    .map(client => { const monitor = seen[client.monitor].monitor; return { display: monitor.name, x: client.at[0] - monitor.x, y: client.at[1] - monitor.y, w: client.size[0], h: client.size[1] } })
                root.stamp++
                if (!root.displays.includes(root.display)) root.display = root.displays[0] ?? ""
                if (root.displays.length == 0) root.kind = ""
                root.ready = root.kind != ""
            }
        }
    }
    Process { id: cleaner; command: ["sh", "-c", "rm -f \"$XDG_RUNTIME_DIR\"/szatomi-screen-*.ppm"] }

    // The area is in the display's own coordinates, and the picture in its real pixels
    function take(display, area) {
        const what = mode, screen = Quickshell.screens.find(screen => screen.name == display)
        if (!screen || area.width < 1 || area.height < 1) return
        root.last = area
        if (kind == "record") {
            root.kind = ""; root.ready = false; cleaner.running = true
            Recorder.start(display, what == "display" ? null : Qt.rect(screen.x + area.x, screen.y + area.y, area.width, area.height))
            return
        }
        const file = `${folder}/Screenshot ${Qt.formatDateTime(new Date(), "yyyy-MM-dd hh.mm.ss")}.png`
        cutter.display = display
        cutter.what = what
        cutter.file = file
        // The real pixels, however the display is scaled
        cutter.command = ["sh", "-c", `
            mkdir -p "$(dirname "$2")"; ls -t "$(dirname "$2")"/*.png 2>/dev/null | tail -n +20 | tr '\\n' '\\0' | xargs -0r rm --
            whole=$(magick identify -format %w "$1") && magick "$1" -crop "$(awk -v s="$whole" -v w="$4" -v a="$3" 'BEGIN { split(a, p, " "); f = s / w; printf "%dx%d+%d+%d", p[3] * f + .5, p[4] * f + .5, p[1] * f + .5, p[2] * f + .5 }')" +repage -quality 15 "$2" || exit 1
            rm -f "$XDG_RUNTIME_DIR"/szatomi-screen-*.ppm
            case $5 in
                text) magick "$2" -colorspace gray -resize 200% png:- | tesseract - - -l "$(tesseract --list-langs 2>/dev/null | grep -xE '[a-z]{3}(_[a-z]+)?' | grep -vx osd | paste -sd+)" 2>/dev/null ;;
                code) zbarimg -q --raw "$2" ;;
                *) wl-copy --type image/png < "$2" ;;
            esac; true`, "sh", picture(display), file, [area.x, area.y, area.width, area.height].map(Math.round).join(" "), String(screen.width), what]
        root.kind = ""
        root.ready = false
        cutter.running = true
        Clipboard.hush()
    }

    Process {
        id: cutter
        property string display: ""
        property string what: ""
        property string file: ""
        property string said: ""
        // wl-copy stays in the background and would hold the pipe open, so this follows the lines and not the end
        stdout: SplitParser { onRead: line => cutter.said += line + "\n" }
        onStarted: said = ""
        onExited: code => {
            Clipboard.hush()
            if (code != 0) { Notifications.send({ app: "Screenshot", glyph: "screenshot", title: "Screenshot", body: "The picture couldn't be made." }); return }
            const words = said.trim()
            if (what == "text" || what == "code") {
                Clipboard.hush()
                if (words != "") Quickshell.execDetached(["wl-copy", "--", words])
                root.waiting = { display: display, text: words, title: words == "" ? (what == "text" ? "No text there" : "No QR code there") : (what == "text" ? "Text copied" : "QR code copied") }
            } else {
                Sounds.play("screenshot")
                root.waiting = { display: display, file: file }
            }
        }
    }

    // Copies it out of the cache, into the folder for screenshots
    function save(file) {
        const place = Settings.home + "/Pictures/screenshots"
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$2\" && cp -n -- \"$1\" \"$2/\"", "sh", file, place])
    }

    // COLORS

    // A pixel of a display's picture. The file is a short header and three bytes for each pixel
    function pixels(buffer) {
        const bytes = new Uint8Array(buffer)
        let at = 0
        const word = () => { let said = ""; while (bytes[at] > 32) said += String.fromCharCode(bytes[at++]); at++; return said }
        if (word() != "P6") return null
        const w = Number(word()), h = Number(word()); word()
        return { w: w, h: h, at: (x, y) => { const p = at + (Math.max(0, Math.min(h - 1, y)) * w + Math.max(0, Math.min(w - 1, x))) * 3; return "#" + [0, 1, 2].map(i => bytes[p + i].toString(16).padStart(2, "0")).join("") } }
    }

    function pick(color) {
        Quickshell.execDetached(["wl-copy", "--", color])
        cancel()
    }
}
