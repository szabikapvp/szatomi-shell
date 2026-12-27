import QtQuick

import qs.config

// A wallpaper: a file, or one the shell draws itself, which has a light and a dark side: "ascii", "logo", "plain", or
// "dots:" and the name of an icon. The lower left stays calm, because the clock of the lock screen is there
Rectangle {
    id: root

    property string file: "ascii"
    readonly property bool drawn: !file.includes("/")
    readonly property string kind: file.split(":")[0]
    readonly property string sign: file.split(":")[1] || "leaf-one"
    readonly property bool ready: drawn || picture.status == Image.Ready || picture.status == Image.Error
    property bool waits: false

    color: Colors.bg
    clip: true

    Image {
        id: picture
        anchors.fill: parent
        visible: !root.drawn
        source: root.drawn ? "" : "file://" + root.file.split("/").map(encodeURIComponent).join("/")
        fillMode: Image.PreserveAspectCrop
        asynchronous: root.waits
        sourceSize: Qt.size(root.width, root.height)
        cache: false
    }
    Loader {
        anchors.fill: parent
        sourceComponent: ({ ascii: ascii, dots: dots, logo: logo })[root.kind] ?? null
    }
    // All sizes follow the width, so a small preview looks the same
    readonly property real part: width / 1920
    Component { id: ascii; Ascii { reacts: false; still: true; zoom: root.part / Settings.textFactor } }
    Component {
        id: dots
        Item {
            DotIcon {
                readonly property int step: Math.max(2, Math.round(48 * root.part))
                x: parent.width - width + step
                y: Math.round((parent.height - height) / 2)
                fine: step
                name: root.sign
                ink: Colors.borderStrong
            }
        }
    }
    Component { id: logo; Item { Logo { size: Math.round(root.width * 2.1 * 288 / 1360); x: -Math.round(root.width * 0.62); y: Math.round((parent.height - height) / 2); color: Colors.border } } }
}
