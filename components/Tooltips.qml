pragma Singleton

import QtQuick

// Knows whether a tooltip was just open, so the next one doesn't wait
QtObject {
    id: root

    property bool warm: false

    readonly property Timer cooling: Timer {
        interval: 300
        onTriggered: root.warm = false
    }

    function closed() {
        warm = true
        cooling.restart()
    }
}
