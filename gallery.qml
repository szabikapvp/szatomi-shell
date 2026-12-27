import QtQuick
import Quickshell
import "components"
import qs.config

// Every shared control on one sheet, for checking them against the guidebook. Run: qs -p gallery.qml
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
                width: 360; height: 636; radius: Settings.radiusLg; color: Colors.surface; clip: true
                Ascii { width: parent.width; height: 200 }
                DotIcon { x: 16; y: 216; name: "alert" }
                DotIcon { x: 176; y: 216; size: 72; name: "music-note-2" }
                DotChart { x: 16; y: 376; width: 326; rows: 8; now: true; values: Array.from({ length: 60 }, (_, i) => 50 + 45 * Math.sin(i / 3)) }
                KeyCaps { x: 16; y: 460; keys: ["Super", "Shift", "S"] }
            }
        }
    }
}
