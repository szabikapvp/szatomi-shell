import QtQuick

import qs.config

// What is in it comes and goes square by square, from the point `from`. Only for locking, startup, light and dark, and
// a new wallpaper. 32 squares fit across the screen
Item {
    id: root

    default property alias content: holder.data
    property bool shown: true
    property point from: Qt.point(width / 2, height / 2)
    readonly property bool running: clock.running
    signal settled()

    // 0 to 1, how far it has come since `shown` changed
    property real progress: 1
    property bool ready: false
    Component.onCompleted: ready = true
    onShownChanged: {
        if (!ready) return
        if (Settings.still) { progress = 1; settled(); return }
        progress = 0
        clock.start()
    }

    // There or not, at once
    function put(on) { ready = false; clock.stop(); progress = 1; shown = on; ready = true }

    FrameAnimation {
        id: clock
        onTriggered: {
            // A stall only counts as a slow frame, so the first squares are always seen
            root.progress = Math.min(1, root.progress + Math.min(frameTime, 1 / 30) * 1000 / Settings.squaresTime)
            if (root.progress < 1) return
            stop()
            root.settled()
        }
    }

    Item {
        id: holder
        anchors.fill: parent
        visible: root.shown || root.running
        layer.enabled: root.running
        layer.effect: ShaderEffect {
            property real progress: root.progress
            property real leaving: root.shown ? 0 : 1
            property real cell: Math.ceil(root.width / 32)
            property vector2d size: Qt.vector2d(root.width, root.height)
            property vector2d from: Qt.vector2d(root.from.x, root.from.y)
            fragmentShader: Qt.resolvedUrl("shaders/squares.frag.qsb")
        }
    }
}
