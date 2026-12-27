import QtQuick
import Quickshell

import qs.components
import qs.config
import qs.services

Page {
    Group {
        id: box
        Item {
            x: -Settings.space4
            width: parent.width + Settings.space4 * 2
            height: Settings.px(180)
            Ascii { anchors.fill: parent; anchors.topMargin: Settings.space1; anchors.leftMargin: Settings.space2; anchors.rightMargin: Settings.space2 }
            Rectangle { x: Settings.space4 - Settings.space2; anchors.verticalCenter: parent.verticalCenter; width: logo.width + Settings.space2 * 2; height: logo.height + Settings.space2 * 2; color: box.color
                Logo { id: logo; anchors.centerIn: parent } }
        }
        Repeater {
            model: System.facts
            SetRow { required property var modelData; required property int index; line: index > 0; label: modelData[0]; StyledText { quiet: true; text: modelData[1]; width: Math.min(implicitWidth, box.inner * 0.65); elide: Text.ElideRight } }
        }
    }
    Button { id: copy; tone: Colors.ground; glyph: "copy"; text: "Copy all"; onClicked: { Clipboard.hush(); Quickshell.execDetached(["wl-copy", "--", System.facts.map(fact => fact[0] + ": " + fact[1]).join("\n")]); say("Copied") } }
}
