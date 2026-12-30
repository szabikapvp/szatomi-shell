pragma Singleton

import QtQuick

import qs.values

// The guidebook's colors, by what they are for. Light and dark follow the setting. Things that can also sit in a black
// box or on a float take a tone, which holds the same names for each ground
QtObject {
    id: root

    Component.onCompleted: Szatomi.dark = Qt.binding(() => Settings.dark)
    readonly property bool dark: Szatomi.dark

    readonly property color bg: Szatomi.bg
    readonly property color surface: Szatomi.surface
    readonly property color surfaceSide: Szatomi.surfaceSide
    readonly property color surfaceHover: Szatomi.surfaceHover
    readonly property color control: Szatomi.control
    readonly property color controlHover: Szatomi.controlHover
    readonly property color inverse: Szatomi.inverse
    readonly property color inverseHover: Szatomi.inverseHover
    readonly property color textOnInverse: Szatomi.textOnInverse
    readonly property color border: Szatomi.border
    readonly property color borderStrong: Szatomi.borderStrong
    readonly property color text: Szatomi.text
    readonly property color muted: Szatomi.muted
    readonly property color faint: Szatomi.faint
    readonly property color dim: Szatomi.dim

    // What is live, today, a pointer and the control center button. The user can pick another color for these
    readonly property bool stockAccent: Settings.accent == "#d71921"
    readonly property color accent: Settings.accent
    readonly property color accentHover: stockAccent ? Szatomi.accentHover : Qt.darker(accent, 1.2)
    readonly property color textOnAccent: contrast(accent, "#ffffff") >= 3 ? "#ffffff" : "#0a0a0a"

    // Both modes at once, for the small drawings to choose from. The same values as in Szatomi
    function of(isDark) { return isDark ? { bg: "#000000", surface: "#151514", desktop: "#4a4a47", text: "#f3f2ee" } : { bg: "#efeeea", surface: "#ffffff", desktop: "#c9c8c2", text: "#0a0a0a" } }

    // Errors and deleting are always red
    readonly property color error: Szatomi.accent
    readonly property color errorHover: Szatomi.accentHover
    readonly property color textOnError: Szatomi.textOnAccent

    component Tone: QtObject {
        property color fill
        property color hover
        property color text
        property color muted
        property color faint: root.faint
        property color control
        property color controlHover
        // Empty tick boxes and switches that are off
        property color controlOff
        property color selected
        property color selectedHover
        property color textOnSelected
        property color mutedOnSelected
        property color accentText
        property color errorText
        property color line
        property color ring
    }

    // White panels and boxes
    readonly property Tone plain: Tone {
        fill: Szatomi.surface
        hover: Szatomi.surfaceHover
        text: Szatomi.text
        muted: Szatomi.muted
        control: Szatomi.control
        controlHover: Szatomi.controlHover
        controlOff: Szatomi.controlActive
        selected: Szatomi.inverse
        selectedHover: Szatomi.inverseHover
        textOnSelected: Szatomi.textOnInverse
        mutedOnSelected: Szatomi.inverseMuted
        accentText: root.readable(Szatomi.accentText, Szatomi.surface)
        errorText: Szatomi.accentText
        line: Szatomi.border
        ring: Szatomi.focus
    }

    // Right on the cream
    readonly property Tone ground: Tone {
        fill: Szatomi.bg
        hover: Szatomi.control
        text: Szatomi.text
        muted: Szatomi.muted
        control: Szatomi.control
        controlHover: Szatomi.controlHover
        controlOff: Szatomi.controlActive
        selected: Szatomi.inverse
        selectedHover: Szatomi.inverseHover
        textOnSelected: Szatomi.textOnInverse
        mutedOnSelected: Szatomi.inverseMuted
        accentText: root.readable(Szatomi.accentText, Szatomi.bg)
        errorText: Szatomi.accentText
        line: Szatomi.borderStrong
        ring: Szatomi.focus
    }

    // Inside a black box, where everything swaps
    readonly property Tone black: Tone {
        fill: Szatomi.inverse
        hover: Szatomi.inverseHover
        text: Szatomi.textOnInverse
        muted: Szatomi.inverseMuted
        faint: Szatomi.inverseMuted
        control: Szatomi.inverseControl
        controlHover: Szatomi.inverseControlHover
        controlOff: Szatomi.inverseControlHover
        selected: Szatomi.textOnInverse
        selectedHover: Szatomi.dark ? "#2a2a29" : "#dad9d3"
        textOnSelected: Szatomi.inverse
        mutedOnSelected: Szatomi.dark ? "#a19f9a" : "#5f5e5a"
        accentText: root.readable(Szatomi.inverseAccentText, Szatomi.inverse)
        errorText: Szatomi.inverseAccentText
        line: Szatomi.inverseControl
        ring: Szatomi.textOnInverse
    }

    // Menus, tooltips and short messages
    readonly property Tone floating: Tone {
        fill: Szatomi.float
        hover: Szatomi.floatHover
        text: Szatomi.text
        muted: Szatomi.muted
        control: Szatomi.floatHover
        controlHover: Szatomi.floatActive
        controlOff: Szatomi.floatActive
        selected: Szatomi.inverse
        selectedHover: Szatomi.inverseHover
        textOnSelected: Szatomi.textOnInverse
        mutedOnSelected: Szatomi.inverseMuted
        accentText: root.readable(Szatomi.accentTextStrong, Szatomi.float)
        errorText: Szatomi.accentTextStrong
        line: Szatomi.floatHover
        ring: Szatomi.focus
    }

    // Over a picture of the screen, which can have any color: always white on something darker
    readonly property Tone veil: Tone {
        fill: Qt.alpha(Szatomi.szatomiBlack, 0.45)
        text: Szatomi.szatomiWhite
        muted: Szatomi.szatomiWhite
        ring: Szatomi.szatomiWhite
    }

    // Right on a wallpaper, white or black. One color for everything, because gray can't be read on every picture
    readonly property Tone overDark: Tone {
        fill: Szatomi.szatomiBlack
        hover: Qt.alpha(Szatomi.szatomiWhite, 0.14)
        text: Szatomi.szatomiWhite
        muted: Szatomi.szatomiWhite
        control: Qt.alpha(Szatomi.szatomiWhite, 0.14)
        controlHover: Qt.alpha(Szatomi.szatomiWhite, 0.22)
        errorText: "#ff8a8e"
        ring: Szatomi.szatomiWhite
    }
    readonly property Tone overLight: Tone {
        fill: Szatomi.szatomiWhite
        hover: Qt.alpha(Szatomi.szatomiBlack, 0.1)
        text: Szatomi.szatomiBlack
        muted: Szatomi.szatomiBlack
        control: Qt.alpha(Szatomi.szatomiBlack, 0.1)
        controlHover: Qt.alpha(Szatomi.szatomiBlack, 0.16)
        errorText: "#98090f"
        ring: Szatomi.szatomiBlack
    }

    // How much of a tone's ground has to lie over these colors until its text can be read on the hardest of them
    function cover(tone, colors) {
        const readable = part => colors.every(color => contrast(Qt.tint(color, Qt.alpha(tone.fill, part)), tone.text) >= 7)
        let part = 0
        while (part < 1 && !readable(part)) part += 0.02
        return part
    }

    // The stock red text, or the user's accent moved lighter or darker until it can be read on the ground
    function readable(stock, ground) {
        if (stockAccent) return stock
        const away = luminance(ground) > 0.4 ? -0.02 : 0.02
        let result = Qt.color(accent)
        while (contrast(result, ground) < 4.5 && result.hslLightness > 0.02 && result.hslLightness < 0.98)
            result = Qt.hsla(Math.max(0, result.hslHue), result.hslSaturation, result.hslLightness + away, 1)
        return result
    }

    // WCAG relative luminance and contrast ratio
    function luminance(value) {
        const color = Qt.color(value)
        const linear = part => part <= 0.03928 ? part / 12.92 : Math.pow((part + 0.055) / 1.055, 2.4)
        return 0.2126 * linear(color.r) + 0.7152 * linear(color.g) + 0.0722 * linear(color.b)
    }

    function contrast(a, b) {
        const la = luminance(a)
        const lb = luminance(b)
        return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05)
    }
}
