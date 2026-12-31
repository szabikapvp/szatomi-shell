import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io

import qs.components
import qs.config
import qs.services

// The lock and login screen of one display: a blurred wallpaper, the clock at the lower left, and the password in its
// place while it's typed. Nothing has a box, so the picture gets darker or lighter until all of it can be read. It only
// shows `typed`, somebody else checks it
FocusScope {
    id: root

    property string wallpaper: "ascii"
    property var typed
    property bool caps: false
    // More for a login screen: what lies in the corners, and names above the password
    property alias corners: corners.data
    property alias people: people.data
    readonly property bool writing: typed.text != "" || typed.problem != "" || typed.busy || typed.ask != "Password"
    // Everything in it is read, so it looks as it will stay
    readonly property bool ready: picture.ready && (picture.drawn || ground.colors.length > 0) && (!box.music || cover.ready)
    // Where the squares start when it opens
    readonly property point center: Qt.point(place.x + Settings.px(160), place.y + place.height - Settings.px(60))
    readonly property int margin: Settings.px(48)
    readonly property bool narrow: width <= Settings.px(1200)

    // Black or white, whichever changes the picture less. What the shell draws itself can always be read
    readonly property var grounds: picture.drawn ? [Colors.bg] : ground.colors.length > 0 ? ground.colors : ["#000000", "#ffffff"]
    readonly property real darker: Colors.cover(Colors.overDark, grounds)
    readonly property real lighter: Colors.cover(Colors.overLight, grounds)
    readonly property var tone: darker <= lighter ? Colors.overDark : Colors.overLight

    ColorQuantizer {
        id: ground
        source: picture.drawn ? "" : "file://" + root.wallpaper.split("/").map(encodeURIComponent).join("/")
        // Fine enough to find something small and dark in a bright picture
        depth: 6
        rescaleSize: 64
    }

    Rectangle { anchors.fill: parent; color: Colors.bg }

    // Small, because it's blurred anyway, and larger than the screen, so its edges aren't darker
    WallpaperPicture {
        id: picture
        width: Math.round(root.width / 4) + 32
        height: Math.round(root.height / 4) + 32
        file: root.wallpaper
        visible: false
        layer.enabled: true
    }
    MultiEffect {
        x: -64
        y: -64
        width: picture.width * 4
        height: picture.height * 4
        source: picture
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: 48
    }
    Rectangle { anchors.fill: parent; color: root.tone.fill; opacity: Math.min(root.darker, root.lighter) }

    TextInput {
        id: input
        width: 1
        height: 1
        opacity: 0
        focus: true
        echoMode: TextInput.NoEcho
        inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        readOnly: root.typed.busy
        onTextChanged: if (text != root.typed.text) root.typed.text = text
        // A display that wakes or comes back gets a new field, which goes on with what is already typed
        Component.onCompleted: text = root.typed.text
        onAccepted: root.typed.enter()
        Keys.onEscapePressed: root.typed.clear()
        Accessible.name: "Password"
    }
    // Every display has its own field for the same words
    Connections { target: root.typed; function onTextChanged() { if (input.text != root.typed.text) input.text = root.typed.text } }

    Item {
        id: place
        x: root.margin
        y: parent.height - height - root.margin
        width: parent.width - x * 2 - (box.visible && !root.narrow ? box.width + Settings.space5 : 0)
        // As high as a wrong password needs, so nothing above it moves
        height: Math.max(clock.height, password.height, Settings.line("h2") + Settings.space2 + Settings.px(128))

        Column {
            id: clock
            visible: !root.writing
            anchors.bottom: parent.bottom
            spacing: Settings.space2
            StyledText { kind: "h2"; tone: root.tone; text: Clock.date }
            Item {
                width: time.implicitWidth * time.scale
                height: Settings.line("clock") * time.scale
                StyledText {
                    id: time
                    // The figures stand on the margin, and their side space isn't counted
                    x: -Settings.px(8) * scale
                    anchors.baseline: parent.bottom
                    anchors.baselineOffset: -Settings.px(7)
                    kind: "clock"
                    tone: root.tone
                    text: Clock.time
                    // Smaller where it doesn't fit
                    scale: Math.min(1, place.width / Math.max(1, implicitWidth))
                    transformOrigin: Item.BottomLeft
                }
            }
        }

        Column {
            id: password
            visible: root.writing
            anchors.bottom: parent.bottom
            spacing: Settings.space2
            StyledText {
                visible: text != ""
                width: place.width
                wrapMode: Text.Wrap
                kind: "h2"
                text: root.typed.problem || root.typed.note || (root.caps ? "Caps lock is on." : "")
                color: root.typed.problem != "" ? root.tone.errorText : root.tone.text
            }
            StyledText { visible: root.typed.problem == ""; kind: "h2"; tone: root.tone; text: root.typed.ask }
            Item {
                width: place.width
                height: Settings.px(128)
                clip: true
                Row {
                    // The end stays in view
                    x: Math.min(0, parent.width - width)
                    height: parent.height
                    spacing: Settings.px(4)
                    Cipher { anchors.verticalCenter: parent.verticalCenter; spacing: Settings.px(2); size: Settings.px(104); color: root.tone.text; count: root.typed.text.length }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; visible: !root.typed.busy; width: Settings.px(4); height: Settings.px(88); color: root.tone.text }
                }
            }
        }
    }

    Row { id: people; x: root.margin; y: place.y - height - Settings.space5; spacing: Settings.space2 }

    // What is playing and the battery
    Row {
        id: box
        readonly property bool music: song.title != ""
        visible: (music || Battery.available) && !(root.writing && root.narrow)
        x: parent.width - width - root.margin
        y: root.narrow ? root.margin : parent.height - height - root.margin
        spacing: Settings.space4

        Cover { id: cover; visible: box.music; size: Settings.px(72); tone: root.tone; source: song.cover }
        Column {
            visible: box.music
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(Math.max(title.implicitWidth, artist.implicitWidth), Settings.wide(200))
            StyledText { id: title; width: parent.width; elide: Text.ElideRight; kind: "action"; tone: root.tone; text: song.title }
            StyledText { id: artist; width: parent.width; elide: Text.ElideRight; tone: root.tone; text: song.artist }
        }
        Row {
            component Key: Button { kind: "quiet"; tone: root.tone; focusPolicy: Qt.NoFocus; property string says; onClicked: Quickshell.execDetached(["qs", "-p", Quickshell.shellPath("shell.qml"), "ipc", "call", "player", says]) }
            visible: box.music
            anchors.verticalCenter: parent.verticalCenter
            Key { glyph: "previous"; tip: "Back"; says: "previous" }
            Key { glyph: song.playing ? "pause" : "play"; tip: song.playing ? "Pause" : "Play"; says: "toggle" }
            Key { glyph: "next"; tip: "Next"; says: "next" }
        }
        // An empty battery is red where red can be read
        DotRow { visible: Battery.available; anchors.verticalCenter: parent.verticalCenter; count: 5; dot: 6; value: Battery.level / 100; color: Battery.critical ? root.tone.errorText : root.tone.text }
    }

    FileView {
        path: Settings.runtime + "/playing.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        adapter: JsonAdapter { id: song; property string title: ""; property string artist: ""; property string cover: ""; property bool playing: false }
    }

    Item { id: corners; anchors.fill: parent }
}
