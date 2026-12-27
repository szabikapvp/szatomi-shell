import QtQuick
import QtQuick.Templates as T
import Quickshell

import qs.components
import qs.config
import qs.services
import qs.utils
import "../bar"

// Songs, albums, artists and playlists as lists. An album, an artist or a playlist opens into its songs. The arrows mark
// a row and Enter plays or opens it. In a playlist songs are dragged to move them, and Delete takes one out
FocusScope {
    id: root

    property string page: "songs"
    // The album, artist or playlist whose songs are shown
    property string opened: ""
    property string search: ""
    property string naming: ""
    readonly property bool inside: page == "songs" || opened != ""
    readonly property string source: page == "songs" ? "" : opened
    readonly property bool own: opened.startsWith("list:")
    readonly property bool movable: own && search == ""
    readonly property string name: opened == "" ? "" : opened == "favorites" ? "Favorites" : own ? Music.listOf(opened)?.name ?? "" : opened.slice(opened.indexOf(":") + 1)
    readonly property var songs: inside ? found(Music.tracksOf(source), track => [track.title, track.artist, track.album]) : []
    readonly property var things: inside ? [] : page == "albums" ? found(Music.albums, one => [one.name, one.artist]) : page == "artists" ? found(Music.artists, one => [one.name])
        : found([{ id: "favorites", name: "Favorites", count: Music.tracksOf("favorites").length }].concat(Array.from(Music.playlists).map(one => ({ id: one.id, name: one.name, count: Music.tracksOf(one.id).length }))), one => [one.name])
    readonly property var rows: inside ? songs : things
    property int marked: -1
    onRowsChanged: if (marked >= rows.length) marked = rows.length - 1

    function found(all, words) {
        const wanted = search.toLowerCase().split(/\s+/).filter(word => word != "")
        return wanted.length == 0 ? all : all.filter(one => { const text = words(one).join(" ").toLowerCase(); return wanted.every(word => text.includes(word)) })
    }
    function find(letter) { finder.forceActiveFocus(); if (letter != "") finder.input.insert(finder.text.length, letter) }
    function show(name) { page = name; opened = ""; naming = ""; marked = -1; finder.text = ""; list.contentY = 0; keys.forceActiveFocus() }
    function open(id) { opened = id; naming = ""; marked = -1; finder.text = ""; list.contentY = 0; keys.forceActiveFocus() }
    function back() { const from = opened; opened = ""; finder.text = ""; marked = things.findIndex(one => one.id == from); keys.forceActiveFocus() }
    function use(index) {
        const row = rows[index]
        if (!row) return
        if (inside) Music.play(source, row.path)
        else open(row.id)
    }
    function mark(index) {
        marked = Math.max(0, Math.min(rows.length - 1, index))
        list.positionViewAtIndex(marked, ListView.Contain)
    }
    function press(event) {
        const moves = event.modifiers & Qt.ControlModifier && movable && marked >= 0
        if (event.key == Qt.Key_Down && moves) { if (marked < songs.length - 1) { Music.moveSong(opened, songs[marked].path, songs[marked + 2]?.path ?? ""); mark(marked + 1) } }
        else if (event.key == Qt.Key_Up && moves) { if (marked > 0) { Music.moveSong(opened, songs[marked].path, songs[marked - 1].path); mark(marked - 1) } }
        else if (event.key == Qt.Key_Down) mark(marked + 1)
        else if (event.key == Qt.Key_Up) mark(marked - 1)
        else if (event.key == Qt.Key_PageDown) mark(marked + 10)
        else if (event.key == Qt.Key_PageUp) mark(marked - 10)
        else if ([Qt.Key_Return, Qt.Key_Enter].includes(event.key)) use(Math.max(0, marked))
        else if (event.key == Qt.Key_Delete && own && marked >= 0) Music.removeSong(opened, songs[marked].path)
        else if (event.key == Qt.Key_Delete && !inside && page == "playlists" && things[marked]?.id.startsWith("list:")) Music.removeList(things[marked].id)
        else if (event.key == Qt.Key_F2 && !inside && page == "playlists" && things[marked]?.id.startsWith("list:")) naming = things[marked].id
        else if (event.key == Qt.Key_Escape && finder.text != "") { finder.text = ""; keys.forceActiveFocus() }
        else if ((event.key == Qt.Key_Escape || event.key == Qt.Key_Backspace) && opened != "") back()
        else return false
        return true
    }

    function songMenu(track) {
        const lists = Array.from(Music.playlists).filter(one => one.id != opened)
        return [{ icon: "heart", text: Music.liked(track.path) ? "Remove from favorites" : "Add to favorites", run: () => Music.like(track.path) }]
            .concat(lists.slice(0, 8).map(one => ({ icon: "add", text: "Add to " + one.name, run: () => Music.addSong(one.id, track.path) })))
            .concat([
                { icon: "add", text: "Add to a new playlist", run: () => { const id = Music.addList("New playlist", [track.path]); show("playlists"); naming = id } },
                { icon: "folder-open", text: "Show in the folder", run: () => Quickshell.execDetached(["xdg-open", track.path.slice(0, track.path.lastIndexOf("/"))]) }
            ])
            .concat(own ? [{ icon: "delete", text: "Take out of the playlist", keys: ["Delete"], danger: true, run: () => Music.removeSong(opened, track.path) }] : [])
    }

    // Has the keyboard for the rows. Reached with Tab it marks one, so you see where you are
    T.Control { id: keys; focus: true; focusPolicy: Qt.TabFocus; onVisualFocusChanged: if (visualFocus && root.marked < 0 && root.rows.length > 0) root.mark(0); Keys.onPressed: event => { if (root.press(event)) event.accepted = true } }

    Rectangle { anchors.fill: parent; radius: Settings.radiusBox; color: Colors.surface }

    // THE TOP

    Item {
        id: top
        x: Settings.space3
        y: Settings.space3
        width: parent.width - x * 2
        height: Settings.control
        readonly property bool narrow: width < tabs.implicitWidth + Settings.px(140)

        Tabs {
            id: tabs
            visible: root.opened == "" && !(top.narrow && (finder.activeFocus || finder.text != ""))
            focusPolicy: Qt.NoFocus
            width: Math.min(implicitWidth, (plus.visible ? plus.x : finder.x) - Settings.space2)
            tabs: [{ value: "songs", text: "Songs" }, { value: "albums", text: "Albums" }, { value: "artists", text: "Artists" }, { value: "playlists", text: "Playlists" }]
            current: root.page
            onPicked: value => root.show(value)
        }
        Row {
            id: title
            visible: root.opened != ""
            spacing: Settings.space2
            Button { kind: "quiet"; glyph: "arrow-left"; tip: "Back"; tipKeys: ["Esc"]; onClicked: root.back() }
            StyledText { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, finder.x - x - Settings.space2); elide: Text.ElideRight; kind: "h3"; text: root.name }
        }
        Button { id: plus; visible: root.page == "playlists" && root.opened == ""; x: finder.x - width - Settings.space2; glyph: "add"; tip: "New playlist"; onClicked: root.naming = Music.addList("New playlist") }
        Field {
            id: finder
            anchors.right: parent.right
            width: top.narrow && !activeFocus && text == "" ? Settings.control : Math.min(Settings.px(200), parent.width - Settings.control - Settings.space2)
            glyph: "search"
            hint: "Search"
            onTextChanged: { root.search = text.trim(); root.marked = text == "" ? -1 : 0; list.contentY = 0 }
            keysFirst: Item { Keys.onPressed: event => { if (![Qt.Key_Backspace, Qt.Key_Delete, Qt.Key_F2].includes(event.key) && root.press(event)) event.accepted = true } }
        }
    }

    // THE ROWS

    ListView {
        id: list
        x: Settings.space1
        y: top.y + top.height + Settings.space2
        width: parent.width - x * 2
        height: parent.height - y - Settings.space1
        clip: true
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {}
        model: ScriptModel { values: root.rows; objectProp: root.inside ? "path" : "id" }
        Wheel { view: list }

        // The row a hand holds, and where it would go
        property int from: -1
        property int to: -1

        delegate: Item {
            id: row
            required property var modelData
            required property int index
            // Told by the row itself, the page changes a moment before the rows do
            readonly property bool song: modelData.path !== undefined
            readonly property bool plays: song ? modelData.path == Music.currentPath : Music.playlist == modelData.id && Music.current != null
            readonly property bool held: list.from == index
            readonly property bool named: root.naming != "" && root.naming == modelData.id
            width: list.width
            height: line.implicitHeight
            z: held ? 1 : 0

            transform: Translate {
                y: row.held ? drag.at : list.from < 0 ? 0 : row.index > list.from && row.index <= list.to ? -row.height : row.index < list.from && row.index >= list.to ? row.height : 0
                Behavior on y { enabled: list.from >= 0 && !row.held; Anim {} }
            }

            DragHandler {
                id: drag
                property real start: 0
                readonly property real at: active ? centroid.scenePosition.y - start : 0
                enabled: root.movable && root.naming == ""
                target: null
                dragThreshold: Settings.dragDistance
                xAxis.enabled: false
                onActiveChanged: {
                    if (active) { start = centroid.scenePressPosition.y; list.to = row.index; list.from = row.index; return }
                    const from = list.from, to = list.to, songs = root.songs
                    list.from = -1; list.to = -1
                    if (from >= 0 && to != from) Music.moveSong(root.opened, songs[from].path, songs[to > from ? to + 1 : to]?.path ?? "")
                }
                onAtChanged: if (active && list.from >= 0) list.to = Math.max(0, Math.min(root.songs.length - 1, Math.round(row.index + at / row.height)))
            }

            Dragging { active: drag.active }
            ListRow {
                id: line
                width: parent.width
                visible: !row.named
                focusPolicy: Qt.NoFocus
                radius: Settings.inner(Settings.radiusBox, Settings.space1, Settings.radiusFloat)
                on: row.plays && row.song
                highlighted: row.index == root.marked || row.held
                text: row.song ? row.modelData.title : row.modelData.name
                detail: !row.song && root.page == "albums" ? row.modelData.artist : ""
                onClicked: { root.marked = row.index; root.use(row.index) }
                onRightClicked: (x, y) => {
                    root.marked = row.index
                    menu.entries = row.song ? root.songMenu(row.modelData) : [{ icon: "play", text: "Play", run: () => Music.play(row.modelData.id) }].concat(row.modelData.id.startsWith("list:") ? [
                        { icon: "rename", text: "Rename", keys: ["F2"], run: () => root.naming = row.modelData.id },
                        { icon: "delete", text: "Delete", keys: ["Delete"], danger: true, run: () => Music.removeList(row.modelData.id) }] : [])
                    menu.openAt(x, y)
                }

                lead: Item {
                    width: Settings.px(row.song ? 22 : 24)
                    height: Settings.iconSize
                    StyledText { visible: row.song && !row.plays; anchors.verticalCenter: parent.verticalCenter; quiet: true; text: row.index + 1 }
                    MusicDots { visible: row.song && row.plays; anchors.verticalCenter: parent.verticalCenter; color: Colors.textOnInverse }
                    Cover { visible: root.page == "albums" && !row.song; anchors.verticalCenter: parent.verticalCenter; size: Settings.px(28); source: !row.song && row.modelData.cover ? Music.fileUrl(row.modelData.cover) : "" }
                    Icon { visible: !row.song && root.page != "albums"; anchors.verticalCenter: parent.verticalCenter; name: root.page == "artists" ? "person" : row.modelData.id == "favorites" ? "heart" : "text-bullet-list"; filled: row.modelData.id == "favorites" }
                }

                StyledText { visible: row.song && line.width > Settings.px(460); anchors.verticalCenter: parent.verticalCenter; width: line.width * 0.3; elide: Text.ElideRight; text: row.song ? row.modelData.artist : ""; color: line.on ? line.tone.mutedOnSelected : line.tone.muted }
                Pressable {
                    readonly property bool liked: row.song && Music.liked(row.modelData.path)
                    visible: row.song
                    // Its place is kept, so nothing moves when it comes
                    opacity: liked || line.hovered || row.index == root.marked ? 1 : 0
                    width: Settings.iconSize
                    height: Settings.iconSize
                    anchors.verticalCenter: parent.verticalCenter
                    focusPolicy: Qt.NoFocus
                    tip: liked ? "Remove from favorites" : "Add to favorites"
                    onClicked: Music.like(row.modelData.path)
                    contentItem: Icon { name: "heart"; filled: parent.liked; color: parent.liked ? line.ink : line.on ? line.tone.mutedOnSelected : line.tone.muted }
                }
                StyledText { anchors.verticalCenter: parent.verticalCenter; width: Math.max(implicitWidth, Settings.px(36)); horizontalAlignment: Text.AlignRight; text: row.song ? (row.modelData.duration > 0 ? Music.formatTime(row.modelData.duration) : "") : row.modelData.count; color: line.on ? line.tone.mutedOnSelected : line.tone.muted }
            }

            // The name of a playlist, written where it stands
            Loader {
                active: row.named
                anchors.fill: parent
                anchors.leftMargin: Settings.space2
                anchors.rightMargin: Settings.space2
                sourceComponent: Field {
                    text: row.modelData.name
                    hint: "Name"
                    function done(keep) { if (root.naming == "") return; if (keep && text.trim() != "") Music.renameList(row.modelData.id, text.trim()); root.naming = ""; keys.forceActiveFocus() }
                    onAccepted: done(true)
                    Keys.onEscapePressed: done(false)
                    onActiveFocusChanged: if (!activeFocus) done(true)
                    Component.onCompleted: { forceActiveFocus(); input.selectAll() }
                }
            }
        }
    }

    Column {
        visible: root.rows.length == 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: list.y + Math.max(0, (list.height - height) / 2)
        spacing: Settings.space3
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, list.width - Settings.space5 * 2)
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            quiet: true
            text: root.search != "" ? "Nothing found." : !Music.scanned ? "Looking for songs." : root.opened == "favorites" ? "The heart of a song puts it here." : root.own ? "Right click a song to add it." : `No songs in the folder ${Settings.musicFolder.split("/").filter(part => part != "").pop() ?? ""} yet.`
        }
        Button { visible: root.search == "" && Music.scanned && root.opened == ""; anchors.horizontalCenter: parent.horizontalCenter; text: "Choose the folder"; onClicked: Panels.settings("audio") }
    }

    Menu { id: menu; target: root }
}
