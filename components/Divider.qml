import QtQuick

import qs.config

// The one faint line there is, between rows of the same list
Rectangle {
    property var tone: Colors.plain
    implicitHeight: Settings.hairline
    color: tone.line
}
