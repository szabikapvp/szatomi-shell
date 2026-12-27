import QtQuick

import qs.components
import qs.config
import qs.services
import "../../barmenu"

// The month with today in red. In 2 × 1 only today
Box {
    id: root
    acts: false
    contentItem: Item {
        Column {
            visible: root.h == 1
            x: Settings.space3
            anchors.verticalCenter: parent.verticalCenter
            StyledText { kind: "h2"; text: Clock.now.getDate(); color: Colors.plain.accentText }
            StyledText { quiet: true; text: Qt.locale("en_US").toString(Clock.now, "dddd") }
        }
        Loader {
            active: root.h > 1
            x: Settings.space3
            y: Settings.space2
            width: parent.width - Settings.space3 * 2
            sourceComponent: Month { small: root.w < 4; tall: root.height - Settings.space2 * 2 }
        }
    }
}
