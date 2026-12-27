import QtQuick
import QtQuick.Layouts
import "../../components"
import "../../components/widgets"

import qs.old.config
import qs.services

// The music player: the cover on the left, what's playing and the controls on the right. The library button swaps
// in the song and playlist browser, back from there returns here. Space plays and pauses wherever the keyboard is
RowLayout {
    id: root

    signal back()
    signal pageRequested(url page, var properties)

    readonly property int preferredWidth: Settings.musicPageWidth
    readonly property Item initialFocus: playButton

    readonly property bool empty: Music.scanned && Music.tracks.length == 0
    readonly property var track: Music.current

    // Picks up songs added since the last look
    Component.onCompleted: Music.scan()

    height: Settings.musicPlayerHeight
    spacing: Settings.spacing * 2

    Keys.onPressed: (event) => {
        if (event.key != Qt.Key_Space) return
        Music.toggle()
        event.accepted = true
    }

    AlbumCover {
        Layout.preferredWidth: Settings.musicPlayerHeight
        Layout.preferredHeight: Settings.musicPlayerHeight
        source: root.track?.cover ?? ""
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: Settings.spacing

        RowLayout {
            Layout.fillWidth: true
            spacing: Settings.spacing

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: 0

                StyledText {
                    text: root.empty ? "No songs yet" : root.track ? root.track.title : "Not playing"
                    color: Colors.text
                    font.pixelSize: Settings.px(24)
                    font.family: Settings.fontFamily
                    font.weight: 900
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                StyledText {
                    text: {
                        if (root.empty) return "Add songs to " + Settings.musicFolder
                        if (Music.error != "") return Music.error
                        if (root.track) return Music.credit(root.track)
                        return "Pick a song in the library, or press play"
                    }
                    color: Music.error != "" ? Colors.primary : Qt.alpha(Colors.text, 0.6)
                    font.pixelSize: Settings.fontSize
                    font.family: Settings.fontFamily
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                // Where the song plays from
                StyledText {
                    visible: root.track != null && Music.currentPlaylist != null
                    text: Music.currentPlaylist?.name ?? ""
                    color: Qt.alpha(Colors.text, 0.4)
                    font.pixelSize: Settings.fontSize - Settings.px(2)
                    font.family: Settings.fontFamily
                    font.bold: true
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            Button {
                icon: "playlist"
                iconOnly: true
                size: "md"
                type: "ghost"
                textColor: Colors.text
                Layout.fillWidth: false
                Layout.alignment: Qt.AlignTop

                onClicked: root.pageRequested(Qt.resolvedUrl("MusicLibraryPage.qml"), {})
            }
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.fillWidth: true
            spacing: Settings.spacing
            opacity: Music.seekable ? 1 : 0.4

            StyledText {
                text: Music.formatTime(seekBar.shownValue)
                color: Qt.alpha(Colors.text, 0.6)
                font.pixelSize: Settings.fontSize - Settings.px(2)
                font.family: Settings.fontFamily
            }

            ValueSlider {
                id: seekBar

                enabled: Music.seekable
                from: 0
                to: Music.duration
                stepSize: 1000
                keyStep: Settings.musicSeekStep
                value: Music.position

                onMoved: (value) => Music.seek(value)
            }

            StyledText {
                text: Music.formatTime(Music.duration)
                color: Qt.alpha(Colors.text, 0.6)
                font.pixelSize: Settings.fontSize - Settings.px(2)
                font.family: Settings.fontFamily
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Settings.spacing

            Button {
                icon: "shuffle"
                iconOnly: true
                size: "md"
                type: "ghost"
                textColor: Music.shuffle ? Colors.primary : Colors.text
                disabled: root.empty
                Layout.fillWidth: false

                onClicked: Music.setShuffle(!Music.shuffle)
            }

            Button {
                icon: "skip-previous"
                iconOnly: true
                size: "md"
                type: "ghost"
                textColor: Colors.text
                disabled: !root.track
                Layout.fillWidth: false

                onClicked: Music.previous()
            }

            Button {
                id: playButton

                icon: Music.playing ? "pause" : "play"
                iconOnly: true
                disabled: root.empty
                Layout.fillWidth: false

                onClicked: Music.toggle()
            }

            Button {
                icon: "skip-next"
                iconOnly: true
                size: "md"
                type: "ghost"
                textColor: Colors.text
                disabled: !root.track
                Layout.fillWidth: false

                onClicked: Music.next()
            }

            // Off, the playlist, or the song
            Button {
                icon: Music.loop == "song" ? "repeat-one" : "repeat"
                iconOnly: true
                size: "md"
                type: "ghost"
                textColor: Music.loop != "off" ? Colors.primary : Colors.text
                disabled: root.empty
                Layout.fillWidth: false

                onClicked: Music.cycleLoop()
            }
        }
    }
}
