import QtQuick

import qs.config

// All text. `kind` is one of the guidebook's sizes, `tone` the ground it stands on. Figures have equal width, so numbers
// that change never move what's beside them
Text {
    id: root

    property string kind: "bodySm"
    property var tone: Colors.plain
    property bool quiet: false
    // A number nobody compares or watches can have the font's own figures
    property bool tabular: true

    readonly property var style: Settings.kinds[kind]
    readonly property real size: style.font.pixelSize * Settings.textFactor

    color: quiet ? tone.muted : tone.text
    textFormat: Text.PlainText
    renderType: Text.NativeRendering
    font.family: style.font.family == "Geist Mono" ? Fonts.mono.name : Fonts.sans.name
    font.pixelSize: Math.round(size)
    // Qt doesn't pick the weight of a variable font that is loaded from a file, so the axis is set too
    font.weight: style.font.weight
    font.variableAxes: ({ wght: style.font.weight })
    font.letterSpacing: style.font.letterSpacing * Settings.textFactor
    font.features: tabular ? { "tnum": 1 } : {}
    lineHeightMode: Text.FixedHeight
    lineHeight: Settings.line(kind)
    verticalAlignment: Text.AlignVCenter
}
