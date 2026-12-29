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
    // The faint line above it, for every row but the first
    property bool line: false
    default property alias control: place.data
    readonly property bool under: below || wanted + place.width + Settings.space4 > width && place.width > Settings.px(60)
    // The name needs its line, an explanation can wrap
    readonly property real wanted: Math.max(name.implicitWidth, Math.min(why.implicitWidth, Settings.px(200)))

    // Free above and below the words and the control, which a box counts as its padding
    readonly property int spare: under ? Settings.space2 : (height - Math.max(words.height, place.height)) / 2

    signal reset()

    width: parent?.width ?? 0
    implicitHeight: under ? words.height + place.height + Settings.space2 * 3 : Math.max(detail != "" ? Settings.rowTall : Settings.row, words.height + Settings.space2, place.height + Settings.space1)

    Divider { visible: root.line; width: parent.width }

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
        StyledText { id: why; visible: root.detail != ""; width: parent.width; wrapMode: Text.Wrap; kind: "label"; quiet: true; text: root.detail }
    }

    Item {
        id: place
        // Not childrenRect: it changes while it's being read when a control wraps
        width: root.below ? root.width : Array.from(children).reduce((most, child) => child.visible ? Math.max(most, child.width) : most, 0)
        height: Array.from(children).reduce((most, child) => child.visible ? Math.max(most, child.height) : most, 0)
        x: root.under ? 0 : root.width - width
        y: root.under ? words.y + words.height + Settings.space2 : (root.height - height) / 2
    }
}
