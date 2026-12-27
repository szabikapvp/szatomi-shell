import QtQuick
import Quickshell
import qs.components
import qs.config

// Every shared control on one sheet, for checking them against the guidebook. Link it into the shell folder and run it with qs -p
ShellRoot {
    PanelWindow {
        id: sheet
        screen: Quickshell.screens.find(screen => screen.name == "TEST") ?? Quickshell.screens[0]
        implicitWidth: 1132
        implicitHeight: 660
        color: Colors.bg

        component Sheet: Rectangle {
            id: box
            property var tone: Colors.plain
            width: 360; height: 636; radius: Settings.radiusLg; color: tone.fill
            Column {
                x: Settings.space4; y: Settings.space4; spacing: Settings.space4
                StyledText { kind: "h3"; text: "Battery"; tone: box.tone }
                Row { StyledText { kind: "num"; text: "84"; tone: box.tone } StyledText { kind: "num"; text: "%"; quiet: true; tone: box.tone } }
                DotRow { value: 0.84; color: box.tone.text }
                StyledText { text: "About 5 hours left"; tone: box.tone }
                StyledText { kind: "label"; quiet: true; text: "Last charged 3 h ago"; tone: box.tone }
                Row {
                    spacing: 8
                    Button { text: "Restart"; kind: "main"; tone: box.tone }
                    Button { text: "Copy"; glyph: "copy"; tone: box.tone }
                    Button { text: "Quiet"; kind: "quiet"; tone: box.tone }
                    Button { text: "Delete"; kind: "danger"; tone: box.tone }
                }
                Row {
                    spacing: 8
                    Button { glyph: "settings"; tone: box.tone }
                    Button { text: "Small"; small: true; glyph: "add"; tone: box.tone }
                    Button { text: "Off"; enabled: false; tone: box.tone }
                    Switch { on: true; tone: box.tone }
                    Switch { on: false; tone: box.tone }
                }
                Options { tone: box.tone; current: 1; options: [{ value: 0, text: "Quiet" }, { value: 1, text: "Balanced" }, { value: 2, text: "Performance" }] }
                Row {
                    spacing: 12
                    Icon { name: "wifi-1"; tone: box.tone }
                    Icon { name: "wifi-1"; filled: true; tone: box.tone }
                    Icon { name: "heart"; filled: true; size: 24; tone: box.tone }
                    Icon { name: "battery-10"; filled: true; size: 24; tone: box.tone }
                    Wait { color: box.tone.text }
                }
                Row { spacing: 8
                    Ruler { width: 240; value: 64; tone: box.tone }
                    StyledText { anchors.verticalCenter: parent.verticalCenter; text: "64%"; tone: box.tone }
                }
                Field { hint: "name@example.com"; tone: box.tone; problem: "That address has no @. Check it." }
                Row { spacing: 8
                    HoldButton { text: "Hold to delete"; filled: 0; tone: box.tone }
                    Tag { text: "running"; mark: "solid"; tone: box.tone }
                    Tag { text: "waiting"; mark: "hatched"; tone: box.tone }
                    Tag { text: "failed"; mark: "red"; tone: box.tone }
                }
            }
        }
        Row { x: 12; y: 12; spacing: 12; Sheet {} Sheet { tone: Colors.black }
            Rectangle {
                width: 360; height: 636; radius: Settings.radiusLg; color: Colors.surface
                Ascii { width: parent.width; height: 90 }
                DotIcon { x: 16; y: 100; size: 72; name: "alert" }
                DotIcon { x: 100; y: 100; size: 72; name: "music-note-2" }
                Row { x: 190; y: 110; spacing: 8; Repeater { model: ["Anna", "Bence", "Dóri", "Máté"]; Person { required property string modelData; name: modelData } } }
                DotChart { x: 16; y: 184; width: 326; rows: 6; now: true; values: Array.from({ length: 60 }, (_, i) => 50 + 45 * Math.sin(i / 3)) }
                Dial { x: 16; y: 248; value: 0.3; number: "18:40"; word: "Tea" }
                Dial { x: 188; y: 248; clock: true; time: new Date(2026, 11, 25, 9, 45, 22) }
                Block { x: 16; y: 416; width: 156; value: 0.64; glyph: "speaker-2"; words: "64%" }
                Block { x: 270; y: 416; standing: true; value: 0.4; glyph: "weather-sunny"; radius: Settings.radiusBox }
                NumberField { x: 16; y: 456; unit: "px"; value: 960; to: 4000 }
                Check { x: 116; y: 456; text: "Remember"; on: true }
                Dropdown { id: drop; x: 16; y: 496; options: ["Berlin", "Budapest", "Vienna", "Prague"].map(t => ({ value: t, text: t })); current: "Budapest" }
                Tabs { x: 16; y: 536; tabs: [{ value: 0, text: "Overview" }, { value: 1, text: "Logs", count: 3 }]; current: 0 }
                MainButton { x: 16; y: 576; glyph: "play" }
                KeyCaps { x: 80; y: 590; keys: ["Super", "Shift", "S"] }
                Button { id: more; x: 200; y: 586; glyph: "more-horizontal"; tip: "More"; onClicked: menu.cover()
                    Menu { id: menu; target: more; entries: [{ icon: "copy", text: "Copy", keys: ["Ctrl", "C"], run: () => {} }, { icon: "edit", text: "Edit", off: "Read only", run: () => {} }, { icon: "delete", text: "Delete", danger: true, run: () => {} }] }
                }
            }
        }
        Timer { interval: 800; running: Quickshell.env("SHOW") == "drop"; onTriggered: drop.open() }
        Timer { interval: 800; running: Quickshell.env("SHOW") == "menu"; onTriggered: menu.cover() }
    }
}
