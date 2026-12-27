import QtQuick
import QtQuick.Layouts
import "../../components"
import "../../components/widgets"

import qs.old.config

// One app in the mixer: its icon, name, what it plays, and its volume. Quiet apps can be set too, their volume
// applies once they play. The mixer fills it in, from Pipewire for apps and from the shell for its own player
ColumnLayout {
    id: root

    property string name
    // An icon from the theme, or one of the shell's own when there's none
    property string image
    property string icon: "speaker"
    property bool playing: false
    // What's playing, empty while quiet
    property string media
    property real volume: 1
    property bool muted: false

    signal moved(real volume)
    signal muteClicked()

    Layout.fillWidth: true
    spacing: Settings.spacing / 2

    RowLayout {
        Layout.fillWidth: true
        spacing: Settings.spacing

        Image {
            visible: root.image != ""
            source: root.image
            sourceSize.width: Settings.buttonIconSize
            sourceSize.height: Settings.buttonIconSize
            Layout.preferredWidth: Settings.buttonIconSize
            Layout.preferredHeight: Settings.buttonIconSize
            fillMode: Image.PreserveAspectFit
            opacity: root.playing ? 1 : 0.6
        }

        Icon {
            visible: root.image == ""
            icon: root.icon
            size: Settings.buttonIconSize
            opacity: root.playing ? 1 : 0.6
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                text: root.name
                color: Colors.text
                font.pixelSize: Settings.fontSize
                font.family: Settings.fontFamily
                font.bold: true
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            StyledText {
                text: root.playing ? root.media || "Playing" : "Not playing"
                color: Qt.alpha(Colors.text, 0.6)
                font.pixelSize: Settings.fontSize - Settings.px(4)
                font.family: Settings.fontFamily
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }
    }

    VolumeSlider {
        volume: root.volume
        muted: root.muted

        onMoved: (volume) => root.moved(volume)
        onMuteClicked: root.muteClicked()
    }
}
