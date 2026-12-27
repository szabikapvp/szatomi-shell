import QtQuick

import qs.config

// A row of a setting: its name and why it's there at the left, the control at the right. Without room beside the name,
// at large sizes or in a narrow panel, the control goes below it. A changed one has a small black square that sets it back
Item {
    id: root

    property string label: ""
    property string detail: ""
    property bool changed: false
    property string normal: ""
    // Controls that always want the whole width
    property bool below: false
    default property alias control: place.data
    readonly property bool under: below || words.implicitWidth + place.width + Settings.space4 > width && place.width > Settings.px(60)

    signal reset()

    width: parent?.width ?? 0
    implicitHeight: (under ? words.height + Settings.space2 + place.height + Settings.space2 : Math.max(detail != "" ? Settings.rowTall : Settings.row, words.height, place.height))

    Pressable {
        id: mark
        visible: root.changed
        x: -width
        width: Settings.space4
        height: Settings.row
        y: words.y + (name.height - height) / 2
        tip: root.normal != "" ? "Back to " + root.normal : "Set it back"
        onClicked: root.reset()
        contentItem: Item { Mark { anchors.centerIn: parent } }
    }

    Column {
        id: words
        width: root.under ? root.width : root.width - place.width - Settings.space4
        y: root.under ? Settings.space2 : (root.height - height) / 2
        StyledText { id: name; width: parent.width; elide: Text.ElideRight; text: root.label }
        StyledText { visible: root.detail != ""; width: parent.width; wrapMode: Text.Wrap; kind: "label"; quiet: true; text: root.detail }
    }

    Item {
        id: place
        width: root.below ? root.width : childrenRect.width
        height: childrenRect.height
        x: root.under ? 0 : root.width - width
        y: root.under ? words.y + words.height + Settings.space2 : (root.height - height) / 2
    }
}
