import QtQuick

import qs.config

// A field whose letters turn into changing signs
Field {
    id: root
    secret: true
    input.color: "transparent"
    input.selectionColor: "transparent"
    input.cursorDelegate: Item {}
    input.inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText

    Item {
        x: root.input.x
        width: root.input.width
        height: Settings.control
        clip: true
        Row {
            anchors.verticalCenter: parent.verticalCenter
            // The end stays in view
            x: Math.min(0, parent.width - width)
            spacing: Settings.hairline * 2
            Cipher { id: signs; anchors.verticalCenter: parent.verticalCenter; count: root.input.text.length }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.input.activeFocus && (root.input.text != "" || blink.on)
                width: Settings.hairline
                height: Settings.px(18)
                color: Colors.text
                Timer { id: blink; property bool on: true; interval: 530; repeat: true; running: root.input.activeFocus && root.input.text == ""; onTriggered: on = !on }
            }
        }
    }
}
