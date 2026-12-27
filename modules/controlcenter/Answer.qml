import QtQuick

import qs.components
import qs.config
import qs.services

// What the assistant says: the question in gray and the answer below it
Rectangle {
    id: root

    implicitHeight: Math.min(words.height, Settings.px(320)) + Settings.space4 * 2
    radius: Settings.radiusBox
    color: Colors.surface

    Scroller {
        id: view
        anchors.fill: parent
        anchors.margins: Settings.space4
        contentHeight: words.height
        // Follows what is being written
        onContentHeightChanged: if (Assistant.thinking) contentY = furthest
        Column {
            id: words
            width: parent.width
            spacing: Settings.space2
            StyledText { width: parent.width; wrapMode: Text.Wrap; quiet: true; text: Assistant.question }
            Wait { visible: Assistant.thinking && Assistant.answer == ""; running: visible }
            StyledText { visible: text != ""; width: parent.width; wrapMode: Text.Wrap; text: Assistant.answer }
            StyledText { visible: text != ""; width: parent.width; wrapMode: Text.Wrap; color: Colors.plain.errorText; text: Assistant.problem }
        }
    }
}
