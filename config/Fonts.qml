pragma Singleton

import QtQuick
import Quickshell.Io

// The shell's own fonts, loaded from its folder so it looks the same whether or not they're installed
QtObject {
    id: root

    readonly property FontLoader sans: FontLoader { source: Qt.resolvedUrl("../fonts/Geist.ttf") }
    readonly property FontLoader mono: FontLoader { source: Qt.resolvedUrl("../fonts/GeistMono.ttf") }
    readonly property FontLoader iconLine: FontLoader { source: Qt.resolvedUrl("../fonts/FluentLine.ttf") }
    readonly property FontLoader iconFilled: FontLoader { source: Qt.resolvedUrl("../fonts/FluentFilled.ttf") }

    // Height of a line of Geist as the font asks for it, in em
    readonly property FontMetrics metrics: FontMetrics {
        font.family: root.sans.name
        font.pixelSize: 100
    }
    readonly property real natural: metrics.height / 100

    // Where the line of an icon sits in its square, in em
    readonly property real iconAscent: 1.0

    readonly property FileView nameFile: FileView {
        path: Qt.resolvedUrl("../fonts/fluent-names.json").toString().replace("file://", "")
        blockLoading: true
    }
    readonly property var names: JSON.parse(nameFile.text())

    // An icon's character is the same in both fonts. One that's missing shows as nothing and is said in the log
    function glyph(name) {
        if (name == "") return ""
        const code = names[name]
        if (!code) {
            console.warn("No Fluent icon called", name)
            return ""
        }
        return String.fromCodePoint(parseInt(code, 16))
    }
}
