import QtQuick
import QtQuick.Layouts

import qs.config
import qs.utils

// kind: "normal", "main" for the one main action of a view, "quiet" without a fill until you point at it, "danger" for
// deleting. When an action worked, say() shows a word in place of the label for a moment
Pressable {
    id: root

    property string kind: "normal"
    property string glyph: ""
    property bool filled: false
    property bool small: false
    // Several of the same kind next to each other keep still
    property bool still: false
    property string said: ""

    readonly property bool alone: text == ""
    readonly property color ink: !enabled ? tone.faint
        : kind == "main" ? tone.textOnSelected
        : kind == "danger" ? tone.errorText : tone.text

    radius: small ? Settings.radiusSm : Settings.radiusMd
    implicitHeight: small ? Settings.controlSmall : Settings.control
    implicitWidth: alone ? implicitHeight : row.implicitWidth + leftPadding + rightPadding
    leftPadding: alone ? 0 : glyph != "" ? Settings.px(small ? 6 : 8) : Settings.px(small ? 8 : 12)
    rightPadding: alone ? 0 : Settings.px(small ? 8 : 12)

    onHoveredChanged: if (hovered && !still && enabled) label.play()
    onVisualFocusChanged: if (visualFocus && !still) label.play()

    function say(word) {
        said = word
        saying.restart()
    }

    Timer {
        id: saying
        interval: 1500
        onTriggered: root.said = ""
    }

    background: Rectangle {
        radius: root.radius
        color: root.kind == "main" && root.enabled ? (root.lit ? root.tone.selectedHover : root.tone.selected)
            : root.lit ? (root.kind == "quiet" ? root.tone.control : root.tone.controlHover)
            : root.kind == "quiet" ? Qt.alpha(root.tone.control, 0) : root.tone.control
        Behavior on color { ColorAnim {} }
    }

    contentItem: Item {
        implicitWidth: row.implicitWidth
        implicitHeight: row.implicitHeight

        Row {
            id: row
            anchors.centerIn: parent
            spacing: Settings.space2

            Icon {
                visible: root.glyph != ""
                anchors.verticalCenter: parent.verticalCenter
                name: root.glyph
                filled: root.filled
                color: root.ink
            }

            // Keeps the label's width while another word is shown
            Item {
                visible: !root.alone
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: label.implicitWidth
                implicitHeight: label.implicitHeight

                ScrambleText {
                    id: label
                    visible: root.said == ""
                    kind: "action"
                    text: root.text
                    ink: root.ink
                }

                StyledText {
                    visible: root.said != ""
                    anchors.centerIn: parent
                    kind: "action"
                    text: root.said
                    color: root.ink
                }
            }
        }
    }
}
