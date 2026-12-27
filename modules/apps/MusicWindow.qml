import QtQuick
import Quickshell

import qs.components
import qs.config
import qs.services

// The music player: what plays at the top, the library below
AppWindow {
    id: root

    title: "Music"
    room: Qt.size(Settings.px(680), Settings.px(720))
    minimumSize: Qt.size(Settings.px(360), Settings.px(360))
    Component.onCompleted: Music.scan()

    FocusScope {
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            const plain = !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            if (event.key == Qt.Key_Space) Music.toggle()
            else if (event.key == Qt.Key_Left && plain) Music.seek(Math.max(0, Music.position - 5000))
            else if (event.key == Qt.Key_Right && plain) Music.seek(Math.min(Music.duration, Music.position + 5000))
            else if (event.key == Qt.Key_Left && event.modifiers & Qt.ControlModifier) Music.previous()
            else if (event.key == Qt.Key_Right && event.modifiers & Qt.ControlModifier) Music.next()
            else if (event.key == Qt.Key_F && event.modifiers & Qt.ControlModifier) library.find("")
            else if (plain && event.text != "" && event.text.charCodeAt(0) > 32 && event.text.charCodeAt(0) != 127) library.find(event.text)
            else return
            event.accepted = true
        }

        // WHAT PLAYS

        Rectangle {
            id: player
            x: Settings.space3
            y: Settings.space3
            width: parent.width - Settings.space3 * 2
            // Too little height is the library's
            visible: root.height > Settings.px(440)
            height: Math.max(cover.size, side.height) + Settings.space3 * 2
            radius: Settings.radiusBox
            color: Colors.surface

            Cover {
                id: cover
                x: Settings.space3
                y: Settings.space3
                radius: Settings.inner(Settings.radiusBox, Settings.space3, Settings.radiusSm)
                // The buttons need their room first. A cover too small to be seen goes
                readonly property int room: parent.width - buttons.width - x - Settings.space5 * 2
                visible: room >= Settings.px(72)
                size: visible ? Math.round(Math.min(Math.max(Settings.px(232), side.height), parent.width * 0.4, room)) : 0
                source: Music.current?.cover ? Music.fileUrl(Music.current.cover) : ""
            }

            Column {
                id: side
                x: cover.visible ? cover.x + cover.size + Settings.space5 : Settings.space5
                width: parent.width - x - Settings.space5
                anchors.verticalCenter: parent.verticalCenter

                Item {
                    width: parent.width
                    height: words.height
                    Column {
                        id: words
                        width: parent.width - heart.width - Settings.space2
                        StyledText { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; kind: "h2"; text: Music.current?.title ?? "Nothing is playing" }
                        StyledText { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; quiet: true; color: Music.error != "" ? Colors.error : Colors.muted; text: Music.error != "" ? "This song can't be played." : Music.current?.artist ?? "Pick a song below." }
                    }
                    Button {
                        id: heart
                        readonly property bool on: Music.current != null && Music.liked(Music.currentPath)
                        anchors.right: parent.right
                        enabled: Music.current != null
                        kind: "quiet"
                        glyph: "heart"
                        filled: on
                        tip: on ? "Remove from favorites" : "Add to favorites"
                        onClicked: Music.like(Music.currentPath)
                    }
                }
                Item { width: 1; height: Settings.space2 }
                SongShape { id: shape; width: parent.width }
                Item {
                    width: shape.length
                    height: now.height
                    StyledText { id: now; kind: "label"; quiet: true; text: Music.formatTime(shape.held >= 0 ? shape.held * Music.duration : Music.position) }
                    StyledText { anchors.right: parent.right; kind: "label"; quiet: true; text: Music.formatTime(Music.duration) }
                }
                Item { width: 1; height: Settings.space2 }
                Row {
                    id: buttons
                    spacing: Settings.space3
                    x: -Settings.space2
                    component Tool: Button { kind: "quiet"; anchors.verticalCenter: parent?.verticalCenter }
                    Tool { glyph: "arrow-shuffle"; kind: Music.shuffle ? "main" : "quiet"; tip: Music.shuffle ? "Play in order" : "Shuffle"; onClicked: Music.setShuffle(!Music.shuffle) }
                    Tool { glyph: "previous"; tip: "Back"; tipKeys: ["Ctrl", "←"]; onClicked: Music.previous() }
                    MainButton { glyph: Music.playing ? "pause" : "play"; tip: Music.playing ? "Pause" : "Play"; tipKeys: ["Space"]; onClicked: Music.toggle() }
                    Tool { glyph: "next"; tip: "Next"; tipKeys: ["Ctrl", "→"]; onClicked: Music.next() }
                    Tool { glyph: Music.loop == "song" ? "arrow-repeat-1" : "arrow-repeat-all"; kind: Music.loop == "off" ? "quiet" : "main"; tip: ({ off: "Repeat the list", playlist: "Repeat the song", song: "Don't repeat" })[Music.loop]; onClicked: Music.cycleLoop() }
                }
            }
        }

        // THE LIBRARY

        Library {
            id: library
            focus: true
            x: Settings.space3
            y: player.visible ? player.y + player.height + Settings.space3 : Settings.space3
            width: parent.width - x * 2
            height: parent.height - y - Settings.space3
        }
    }
}
