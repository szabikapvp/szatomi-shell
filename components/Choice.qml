import QtQuick

import qs.config

// One of a few short options, all in view. Without room for them side by side it is a list that opens
FocusScope {
    id: root

    property var options: []
    property var current
    property var tone: Colors.plain
    // How wide it may get
    property real room: 0
    readonly property bool fits: row.implicitWidth <= room

    signal picked(var value)

    implicitWidth: fits ? row.implicitWidth : Math.min(Settings.wide(200), room)
    implicitHeight: Settings.control

    // Not hidden with visible: the options have to keep their width, it decides which of the two shows
    Options { id: row; focus: root.fits; opacity: root.fits ? 1 : 0; enabled: root.fits; tone: root.tone; options: root.options; current: root.current; onPicked: value => root.picked(value) }
    Dropdown { visible: !root.fits; focus: !root.fits; width: root.width; tone: root.tone; options: root.options; current: root.current; onPicked: value => root.picked(value) }
}
