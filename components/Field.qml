import QtQuick
import QtQuick.Templates as T

import qs.config
import qs.utils

// A field for text, or for a password. `problem` puts a red line around it and the red words under it
FocusScope {
    id: root

    property alias text: input.text
    property alias input: input
    property string hint: ""
    property string glyph: ""
    property string problem: ""
    property bool secret: false
    // Gets the keys before the field does, for a list below it
    property Item keysFirst: null
    property var tone: Colors.plain
    readonly property real radius: Settings.radiusMd

    signal accepted()
    // Typed by the user, not set from outside
    signal edited()

    implicitWidth: Settings.px(240)
    implicitHeight: box.height + (problem != "" ? words.height + Settings.space1 : 0)

    Rectangle {
        id: box
        width: parent.width
        height: Settings.control
        radius: root.radius
        color: hover.hovered && !input.activeFocus ? root.tone.controlHover : root.tone.control
        border.width: root.problem != "" ? Settings.hairline : 0
        border.color: root.tone.errorText
        Behavior on color { ColorAnim {} }

        HoverHandler { id: hover; cursorShape: Qt.IBeamCursor }

        Icon {
            id: sign
            visible: root.glyph != ""
            x: Settings.space2
            anchors.verticalCenter: parent.verticalCenter
            name: root.glyph
            tone: root.tone
        }

        T.TextField {
            id: input
            focus: true
            Keys.forwardTo: root.keysFirst ? [root.keysFirst] : []
            anchors.fill: parent
            anchors.leftMargin: root.glyph != "" ? sign.x + sign.width + Settings.space2 : Settings.padding
            anchors.rightMargin: Settings.padding
            clip: true
            echoMode: root.secret ? TextInput.Password : TextInput.Normal
            verticalAlignment: TextInput.AlignVCenter
            renderType: Text.NativeRendering
            font: example.font
            color: enabled ? root.tone.text : root.tone.faint
            selectionColor: root.tone.selected
            selectedTextColor: root.tone.textOnSelected
            selectByMouse: true
            Accessible.name: root.hint
            onAccepted: root.accepted()
            onTextEdited: root.edited()

            StyledText {
                id: example
                visible: input.text == "" && input.preeditText == ""
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                elide: Text.ElideRight
                quiet: true
                tone: root.tone
                text: root.hint
            }
        }

        // A field with the keyboard in it always has the ring
        FocusRing { target: root; targetRadius: root.radius; tone: root.tone; shown: input.activeFocus }
    }

    StyledText {
        id: words
        visible: root.problem != ""
        y: box.height + Settings.space1
        width: parent.width
        wrapMode: Text.Wrap
        kind: "label"
        color: root.tone.errorText
        text: root.problem
    }
}
