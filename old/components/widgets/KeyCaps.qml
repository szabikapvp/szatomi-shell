import QtQuick
import QtQuick.Layouts
import "../../components"

import qs.old.config
import qs.services

// A shortcut as key caps, combo written the way Hyprland binds it
RowLayout {
    id: root

    property string combo
    // Greyed out, for a shortcut that's off
    property bool dimmed: false
    property string size: "sm"

    spacing: Settings.spacing / 2

    Repeater {
        model: Shortcuts.keys(root.combo)

        Rectangle {
            required property string modelData

            implicitWidth: Math.max(implicitHeight, capText.implicitWidth + Settings.spacing * 2)
            implicitHeight: Settings.buttonHeight[root.size]
            radius: Settings.radiusSm
            color: Qt.alpha(Colors.foreground, 0.1)
            border.width: 1
            border.color: Qt.alpha(Colors.foreground, 0.2)
            opacity: root.dimmed ? 0.5 : 1

            StyledText {
                id: capText
                anchors.centerIn: parent
                text: parent.modelData
                color: Colors.text
                font.pixelSize: Settings.buttonFontSize[root.size]
                font.family: Settings.fontFamily
                font.bold: true
            }
        }
    }
}
