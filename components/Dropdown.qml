import QtQuick

import qs.config
import qs.utils

// One of many. The list covers the field, with the current option where the field was. From 8 options up it can be
// filtered by typing. `options` are { value, text }
Pressable {
    id: root

    property var options: []
    property var current
    property string hint: ""
    readonly property int index: options.findIndex(option => option.value === current)
    readonly property bool filters: options.length >= 8
    property string typed: ""
    readonly property var shown: typed == "" ? options : options.filter(option => option.text.toLowerCase().includes(typed.toLowerCase()))
    readonly property int rowsMost: 8

    signal picked(var value)

    implicitWidth: Settings.px(200)
    implicitHeight: Settings.control
    leftPadding: Settings.padding
    rightPadding: Settings.space2
    Accessible.role: Accessible.ComboBox

    onClicked: open()
    Keys.onDownPressed: open()

    function open() {
        typed = ""
        list.currentIndex = Math.max(0, index)
        float.open = true
        list.positionViewAtIndex(list.currentIndex, ListView.Contain)
        const row = list.currentIndex * Settings.row - list.contentY
        float.at = Qt.point(0, filters ? 0 : -Settings.space1 - row)
        ;(filters ? search.input : list).forceActiveFocus()
    }

    function pick(at) {
        const option = shown[at]
        float.open = false
        if (option && option.value !== current) picked(option.value)
    }

    background: Rectangle {
        radius: root.radius
        color: root.lit ? root.tone.controlHover : root.tone.control
        Behavior on color { ColorAnim {} }
    }

    contentItem: Item {
        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - arrow.width - Settings.space2
            elide: Text.ElideRight
            tone: root.tone
            quiet: root.index < 0
            text: root.options[root.index]?.text ?? root.hint
            color: !root.enabled ? root.tone.faint : quiet ? root.tone.muted : root.tone.text
        }
        Icon { id: arrow; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; name: "chevron-down"; color: root.enabled ? root.tone.text : root.tone.faint }
    }

    FloatWindow {
        id: float
        target: root
        implicitWidth: root.width
        implicitHeight: content.height + Settings.space1 * 2
        onDismissed: open = false

        Column {
            id: content
            x: Settings.space1
            y: Settings.space1
            width: parent.width - Settings.space1 * 2

            Field {
                id: search
                visible: root.filters
                width: parent.width
                tone: Colors.floating
                hint: root.options[root.index]?.text ?? "Search"
                text: root.typed
                onEdited: { root.typed = text; list.currentIndex = 0 }
                onAccepted: root.pick(list.currentIndex)
                Keys.onDownPressed: list.incrementCurrentIndex()
                Keys.onUpPressed: list.decrementCurrentIndex()
                Keys.onEscapePressed: root.typed != "" ? root.typed = "" : float.open = false
            }

            StyledText {
                visible: root.shown.length == 0
                width: parent.width
                height: Settings.row
                leftPadding: Settings.padding
                tone: Colors.floating
                quiet: true
                text: `Nothing found for '${root.typed}'.`
            }

            ListView {
                id: list
                width: parent.width
                // Half a row at the end says there is more
                height: Settings.row * (root.shown.length > root.rowsMost ? root.rowsMost - 0.5 : root.shown.length)
                clip: true
                model: root.shown
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 0
                Keys.onReturnPressed: root.pick(currentIndex)
                Keys.onEnterPressed: root.pick(currentIndex)
                Keys.onSpacePressed: root.pick(currentIndex)
                Keys.onEscapePressed: float.open = false

                delegate: FloatRow {
                    required property var modelData
                    required property int index
                    width: list.width
                    text: modelData.text
                    current: modelData.value === root.current
                    marked: index == list.currentIndex
                    onEntered: list.currentIndex = index
                    onClicked: root.pick(index)
                }
            }
        }
    }
}
