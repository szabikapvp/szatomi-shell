import QtQuick

import qs.components
import qs.config
import qs.services
import qs.utils

// The volume, the brightness and the like, for a moment. Grows from the middle, without a bounce
Item {
    id: root

    property bool wanted: false
    readonly property bool there: size.value > 0.5
    // As wide as its words need when they are large
    readonly property int full: Settings.px(240)

    implicitWidth: full
    implicitHeight: Settings.control

    Spring { id: size; to: root.wanted ? root.full : 0; kind: root.wanted ? "panel" : "panelClose" }

    Item {
        anchors.centerIn: parent
        width: size.value
        height: parent.height
        clip: true
        visible: root.there

        Block {
            anchors.centerIn: parent
            width: root.full
            usable: false
            tone: Colors.ground
            value: Popups.value
            glyph: Popups.glyph
            words: Popups.words
        }
    }
}
