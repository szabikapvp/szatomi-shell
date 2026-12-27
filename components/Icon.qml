import QtQuick

import qs.config

// A Fluent icon by its name. A line, filled when what it stands for is on
Text {
    id: root

    property string name: ""
    property bool filled: false
    property int size: Settings.iconSize
    property var tone: Colors.plain

    // Fluent draws these reversed when filled: a full battery would look empty
    readonly property bool reversed: name.startsWith("battery-") || name == "record"

    width: size
    height: size
    text: Fonts.glyph(name)
    textFormat: Text.PlainText
    renderType: Text.NativeRendering
    color: tone.text
    font.family: filled && !reversed ? Fonts.iconFilled.name : Fonts.iconLine.name
    font.pixelSize: size
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    Accessible.ignored: true
}
