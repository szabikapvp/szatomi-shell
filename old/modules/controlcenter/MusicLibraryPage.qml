import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../components"
import "../../components/widgets"

import qs.old.config
import qs.services
import qs.old.utils

// Songs and playlists, in place of the player and taller. Playlists on the left, the picked one's songs on the right.
// Picking a song plays it from its playlist and goes back to the player. Up and Down move in a list, Left and Right
// between the two, and typing searches the songs shown
ColumnLayout {
    id: root

    signal back()

    readonly property int preferredWidth: Settings.musicPageWidth
    readonly property url parentPage: Qt.resolvedUrl("MusicPage.qml")
    readonly property Item initialFocus: songList

    // The playlist shown, the playing one to start with
    property string shown: Music.playlist
    readonly property var shownPlaylist: Music.playlists.find(entry => entry.id == shown) ?? Music.playlists[0] ?? null
    readonly property var songs: Apps.filter(Music.tracksOf(shownPlaylist?.id ?? ""), search.text, track => [track.title, track.artist, track.album])

    height: Settings.musicLibraryHeight
    spacing: Settings.spacing * 2

    function playSong(track) {
        Music.play(shownPlaylist?.id ?? "", track.path)
        back()
    }

    function playAll(shuffled) {
        Music.playAll(shownPlaylist?.id ?? "", shuffled)
        back()
    }

    // Printable keys typed in a list go to the search, like typing on the control center grid opens the launcher
    function typeIntoSearch(event) {
        const code = event.text.charCodeAt(0)
        if (!(code > 32 && code != 127) || event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return false
        search.text += event.text
        search.forceActiveFocus()
        return true
    }

    // 3 h 12 min, or 42 min
    function formatLength(ms) {
        const minutes = Math.round(ms / 60000)
        return minutes >= 60 ? Math.floor(minutes / 60) + " h " + minutes % 60 + " min" : minutes + " min"
    }

    PageHeader {
        title: "Library"
        path: "Music"
        onBack: root.back()

        InputField {
            id: search

            size: "md"
            icon: "search"
            placeholderText: "Search " + (root.shownPlaylist?.name.toLowerCase() ?? "songs")
            radius: Settings.radiusLg
            Layout.fillWidth: false
            Layout.preferredWidth: Settings.px(280)

            // The first match plays, Down goes to the results
            onAccepted: if (root.songs.length > 0) root.playSong(root.songs[songList.currentIndex >= 0 ? songList.currentIndex : 0])
            Keys.onPressed: (event) => {
                if (event.key != Qt.Key_Down) return
                songList.forceActiveFocus()
                event.accepted = true
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: Settings.spacing * 2

        // PLAYLISTS

        Rectangle {
            Layout.preferredWidth: (root.width - Settings.spacing * 2) * 0.36
            Layout.fillWidth: false
            Layout.fillHeight: true

            radius: Settings.radiusMd
            color: Colors.backgroundSubtle

            ListView {
                id: playlistList

                anchors.fill: parent
                anchors.margins: Settings.spacing / 2

                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: Settings.px(2)
                activeFocusOnTab: true
                ScrollBar.vertical: StyledScrollBar {}

                model: ScriptModel {
                    values: Music.playlists
                    objectProp: "id"
                }

                currentIndex: Math.max(0, Music.playlists.findIndex(entry => entry.id == root.shown))
                // Moving with the keys shows each playlist's songs right away
                onCurrentIndexChanged: if (Music.playlists[currentIndex]) root.shown = Music.playlists[currentIndex].id

                // Enter or Right goes into the songs
                Keys.onPressed: (event) => {
                    if (event.key == Qt.Key_Return || event.key == Qt.Key_Enter || event.key == Qt.Key_Right) songList.forceActiveFocus()
                    else if (!root.typeIntoSearch(event)) return
                    event.accepted = true
                }

                delegate: MusicItem {
                    required property var modelData
                    required property int index

                    width: ListView.view.width
                    cover: modelData.cover
                    icon: modelData.id == "" ? "library" : "playlist"
                    text: modelData.name
                    subtext: modelData.count + (modelData.count == 1 ? " song" : " songs")
                    selected: modelData.id == root.shownPlaylist?.id
                    current: modelData.id == Music.playlist && Music.current != null
                    focused: ListView.isCurrentItem && playlistList.activeFocus

                    onClicked: {
                        playlistList.currentIndex = index
                        root.shown = modelData.id
                    }
                }
            }
        }

        // SONGS

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Settings.spacing

            RowLayout {
                Layout.fillWidth: true
                spacing: Settings.spacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    StyledText {
                        text: root.shownPlaylist?.name ?? "All songs"
                        color: Colors.text
                        font.pixelSize: Settings.fontSize
                        font.family: Settings.fontFamily
                        font.bold: true
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    StyledText {
                        readonly property var all: Music.tracksOf(root.shownPlaylist?.id ?? "")

                        text: all.length + (all.length == 1 ? " song · " : " songs · ") + root.formatLength(all.reduce((sum, track) => sum + track.duration, 0))
                        color: Qt.alpha(Colors.text, 0.6)
                        font.pixelSize: Settings.fontSize - Settings.px(2)
                        font.family: Settings.fontFamily
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                Button {
                    icon: "shuffle"
                    iconOnly: true
                    size: "sm"
                    type: "ghost"
                    textColor: Colors.text
                    disabled: root.songs.length == 0
                    Layout.fillWidth: false

                    onClicked: root.playAll(true)
                }
            
                Button {
                    icon: "play"
                    size: "sm"
                    iconOnly: true
                    disabled: root.songs.length == 0
                    Layout.fillWidth: false

                    onClicked: root.playAll(false)
                }
            }

            ListView {
                id: songList

                Layout.fillWidth: true
                Layout.fillHeight: true

                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: Settings.px(2)
                activeFocusOnTab: true
                ScrollBar.vertical: StyledScrollBar {}

                model: ScriptModel {
                    values: root.songs
                    objectProp: "path"
                }

                // Starts on the song playing, a new search on its best match. Both wait for the model to hold the new songs
                Component.onCompleted: startOnCurrent()
                function startOnCurrent() {
                    currentIndex = Math.max(0, root.songs.findIndex(track => track.path == Music.currentPath))
                }
                Connections {
                    target: search
                    function onTextChanged() { Qt.callLater(() => songList.currentIndex = 0) }
                }
                Connections {
                    target: root
                    function onShownChanged() { Qt.callLater(songList.startOnCurrent) }
                }
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

                // Enter plays, Left goes back to the playlists
                Keys.onPressed: (event) => {
                    if (event.key == Qt.Key_Return || event.key == Qt.Key_Enter) {
                        if (root.songs[currentIndex]) root.playSong(root.songs[currentIndex])
                    }
                    else if (event.key == Qt.Key_Left) playlistList.forceActiveFocus()
                    else if (!root.typeIntoSearch(event)) return
                    event.accepted = true
                }

                delegate: MusicItem {
                    required property var modelData
                    required property int index

                    width: ListView.view.width
                    cover: modelData.cover
                    text: modelData.title
                    subtext: Music.credit(modelData)
                    detail: modelData.duration > 0 ? Music.formatTime(modelData.duration) : ""
                    current: modelData.path == Music.currentPath
                    focused: ListView.isCurrentItem && songList.activeFocus

                    onClicked: root.playSong(modelData)
                }

                Loading {
                    anchors.centerIn: parent
                    visible: !Music.scanned && Music.scanning
                }

                StyledText {
                    anchors.fill: parent
                    visible: songList.count == 0 && Music.scanned
                    text: search.text != "" ? "No songs match" : Music.tracks.length == 0 ? "No songs in " + Settings.musicFolder : "This playlist is empty"
                    color: Qt.alpha(Colors.text, 0.6)
                    font.pixelSize: Settings.fontSize
                    font.family: Settings.fontFamily
                    font.weight: 300
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    wrapMode: Text.Wrap
                }
            }
        }
    }
}
