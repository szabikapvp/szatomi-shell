import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io

import qs.components
import qs.config
import qs.services

// The lock and login screen of one display: a blurred wallpaper, the clock at the lower left, and the password in its
// place while it's typed. It only shows `typed`, somebody else checks it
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

    // Text on a wallpaper is black or white, whichever is easier to read there
    readonly property color ink: picture.drawn || ground.colors.length == 0 ? Colors.text : Colors.contrast(ground.colors[0], "#0a0a0a") >= Colors.contrast(ground.colors[0], "#ffffff") ? "#0a0a0a" : "#ffffff"

    ColorQuantizer {
        id: ground
        source: picture.drawn ? "" : "file://" + root.wallpaper.split("/").map(encodeURIComponent).join("/")
        depth: 0
        rescaleSize: 32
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
        height: Math.max(clock.height, password.height, Settings.line("h2") + Settings.space3 * 2 + Settings.space2 + Settings.px(128))

        Column {
            id: clock
            visible: !root.writing
            anchors.bottom: parent.bottom
            spacing: Settings.space2
            StyledText { kind: "h2"; color: root.ink; text: Clock.date }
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
                    color: root.ink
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
            Rectangle {
                visible: said.text != ""
                width: said.width + Settings.space5 * 2
                height: said.height + Settings.space3 * 2
                radius: Settings.radiusBox
                color: Colors.surface
                StyledText {
                    id: said
                    x: Settings.space5
                    y: Settings.space3
                    width: Math.min(implicitWidth, place.width - Settings.space5 * 2)
                    wrapMode: Text.Wrap
                    kind: "h2"
                    text: root.typed.problem || root.typed.note || (root.caps ? "Caps lock is on." : "")
                    color: root.typed.problem != "" ? Colors.plain.errorText : Colors.text
                }
            }
            StyledText { visible: root.typed.problem == ""; kind: "h2"; color: root.ink; text: root.typed.ask }
            Item {
                width: place.width
                height: Settings.px(128)
                clip: true
                Row {
                    // The end stays in view
                    x: Math.min(0, parent.width - width)
                    height: parent.height
                    spacing: Settings.px(4)
                    Cipher { anchors.verticalCenter: parent.verticalCenter; spacing: Settings.px(2); size: Settings.px(104); color: root.ink; count: root.typed.text.length }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; visible: !root.typed.busy; width: Settings.px(4); height: Settings.px(88); color: root.ink }
                }
            }
        }
    }

    Row { id: people; x: root.margin; y: place.y - height - Settings.space5; spacing: Settings.space2 }

    // What is playing and the battery
    Rectangle {
        id: box
        readonly property bool music: song.title != ""
        visible: (music || Battery.available) && !(root.writing && root.narrow)
        x: parent.width - width - root.margin
        y: root.narrow ? root.margin : parent.height - height - root.margin
        width: music ? Math.min(Settings.wide(460), root.width - root.margin * 2) : level.width + Settings.space4 * 2
        height: music ? Settings.px(72) + Settings.space3 * 2 : Settings.control + Settings.space2
        radius: Settings.radiusBox
        color: Colors.surface

        Cover { id: cover; visible: box.music; x: Settings.space3; y: Settings.space3; size: Settings.px(72); source: song.cover }
        Column {
            visible: box.music
            anchors.verticalCenter: parent.verticalCenter
            x: cover.x + cover.width + Settings.space4
            width: buttons.x - x - Settings.space2
            StyledText { width: parent.width; elide: Text.ElideRight; kind: "action"; text: song.title }
            StyledText { width: parent.width; elide: Text.ElideRight; quiet: true; text: song.artist }
        }
        Row {
            id: buttons
            component Key: Button { kind: "quiet"; focusPolicy: Qt.NoFocus; property string says; onClicked: Quickshell.execDetached(["qs", "-p", Quickshell.shellPath("shell.qml"), "ipc", "call", "player", says]) }
            visible: box.music
            anchors.verticalCenter: parent.verticalCenter
            x: (Battery.available ? rule.x : parent.width) - width - Settings.space2
            Key { glyph: "previous"; tip: "Back"; says: "previous" }
            Key { glyph: song.playing ? "pause" : "play"; tip: song.playing ? "Pause" : "Play"; says: "toggle" }
            Key { glyph: "next"; tip: "Next"; says: "next" }
        }
        Rectangle { id: rule; visible: Battery.available && box.music; x: level.x - Settings.space4; anchors.verticalCenter: parent.verticalCenter; width: Settings.hairline; height: Settings.px(36); color: Colors.border }
        DotRow { id: level; visible: Battery.available; x: parent.width - width - Settings.space4; anchors.verticalCenter: parent.verticalCenter; count: 5; dot: 6; value: Battery.level / 100; color: Battery.critical ? Colors.error : Colors.text }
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
