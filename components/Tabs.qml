import QtQuick
import QtQuick.Templates as T

import qs.config

// Views of the same thing. Tab stops once, the arrows change the view. With too little room they scroll sideways. `tabs` are { value, text, count }
T.Control {
    id: root

    property var tabs: []
    property var current
    property var tone: Colors.plain
    readonly property int index: tabs.findIndex(tab => tab.value === current)

    signal picked(var value)

    focusPolicy: Qt.StrongFocus
    implicitWidth: row.implicitWidth
    implicitHeight: Settings.control
    Keys.onLeftPressed: if (index > 0) picked(tabs[index - 1].value)
    Keys.onRightPressed: if (index < tabs.length - 1) picked(tabs[index + 1].value)

    function reveal() {
        const tab = all.itemAt(index)
        if (tab) flick.contentX = Math.max(0, Math.min(tab.x, Math.max(flick.contentX, tab.x + tab.width - flick.width)))
    }
    onIndexChanged: reveal()
    onWidthChanged: reveal()

    contentItem: Flickable {
        id: flick
        clip: contentWidth > width
        interactive: clip
        contentWidth: row.implicitWidth
        boundsBehavior: Flickable.StopAtBounds
        WheelHandler { enabled: flick.clip; onWheel: event => flick.contentX = Math.max(0, Math.min(flick.contentWidth - flick.width, flick.contentX - (event.angleDelta.y || event.angleDelta.x) / 2)) }
        Row {
            id: row
            spacing: Settings.space1
            Repeater {
                id: all
                model: root.tabs
                Rectangle {
                    id: tab
                    required property var modelData
                    required property int index
                    readonly property bool on: index == root.index
                    width: words.implicitWidth + Settings.padding * 2
                    height: Settings.control
                    radius: Settings.radiusMd
                    color: on ? root.tone.selected : area.containsMouse ? root.tone.control : "transparent"

                    Row {
                        id: words
                        anchors.centerIn: parent
                        spacing: Settings.space1
                        StyledText { kind: "action"; text: tab.modelData.text; color: tab.on ? root.tone.textOnSelected : area.containsMouse ? root.tone.text : root.tone.muted }
                        StyledText { visible: (tab.modelData.count ?? 0) > 0; text: tab.modelData.count ?? ""; color: tab.on ? root.tone.mutedOnSelected : root.tone.muted }
                    }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: root.picked(tab.modelData.value) }
                    FocusRing { shown: root.visualFocus && tab.on; tone: root.tone }
                }
            }
        }
    }
}
