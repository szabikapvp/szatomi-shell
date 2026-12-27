import QtQuick
import QtQuick.Layouts
import "../../../components"
import "../../../components/widgets"

import qs.old.config
import qs.services
import qs.old.utils

// What's playing: its cover, title and artist, and on taller tiles how far along it is. A click plays or pauses,
// a right click opens the player. Paused, the cover shows a play button
Tile {
    id: root

    interactive: true
    onActivated: Music.toggle()

    readonly property var track: Music.current
    readonly property bool row: rows == 1
    // Room to keep the cover beside the text, otherwise the text goes under it
    readonly property bool wide: row || columns >= rows * 1.5
    readonly property int inset: row ? (height - Settings.buttonHeight.lg) / 2 : Settings.spacing * 2

    radius: row ? height / 2 : Settings.radiusLg

    // Hover layer
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Qt.alpha(Colors.foreground, mouseArea.pressed ? 0.1 : mouseArea.containsMouse ? 0.05 : 0)

        Behavior on color { enabled: root.settled; ColorAnim {} }
    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        pressAndHoldInterval: Settings.controlCenterHoldDuration

        onClicked: (mouse) => {
            if (mouse.button == Qt.RightButton) root.pageRequested()
            else Music.toggle()
        }
        onPressAndHold: root.held()
    }

    GridLayout {
        anchors.fill: parent
        anchors.margins: root.inset

        columns: root.wide ? 2 : 1
        columnSpacing: Settings.spacing * (root.row ? 1 : 1.5)
        rowSpacing: Settings.spacing

        AlbumCover {
            readonly property int size: root.wide && !root.row ? root.height - root.inset * 2 : Settings.buttonHeight.lg

            source: root.track?.cover ?? ""
            // Paused, the play button takes the place of the note
            icon: Music.playing ? "music" : ""
            radius: root.row ? height / 2 : Settings.radiusMd
            Layout.preferredWidth: size
            Layout.preferredHeight: size
            Layout.alignment: Qt.AlignTop | Qt.AlignLeft

            Rectangle {
                anchors.fill: parent
                color: Qt.alpha(Colors.background, 0.5)
                opacity: Music.playing ? 0 : 1

                Behavior on opacity { Fade {} }

                Icon {
                    anchors.centerIn: parent
                    icon: "play"
                    size: Settings.buttonIconSize
                    color: Colors.text
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // Under the cover the text sits at the bottom, beside it at the top. A single row centers it
            Item {
                visible: root.row || !root.wide
                Layout.fillHeight: true
            }

            StyledText {
                text: Music.scanned && Music.tracks.length == 0 ? "No songs" : root.track?.title ?? "Music"
                color: Colors.text
                font.pixelSize: Settings.fontSize
                font.family: Settings.fontFamily
                font.bold: true
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            StyledText {
                text: root.track ? Music.credit(root.track) : "Not playing"
                color: Qt.alpha(Colors.text, 0.6)
                font.pixelSize: Settings.fontSize - Settings.px(2)
                font.family: Settings.fontFamily
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Item {
                visible: root.wide
                Layout.fillHeight: true
            }

            Slider {
                visible: !root.row
                prop: Music.duration > 0 ? Music.position / Music.duration * 100 : 0
                Layout.topMargin: Settings.spacing
            }
        }
    }
}
