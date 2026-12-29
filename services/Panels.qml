pragma Singleton

import QtQuick
import Quickshell

// Only one large panel is open at a time: a menu of the bar, the control center, or nothing. Each is a name and the
// display it's on
Singleton {
    id: root

    property string open: ""
    property string display: ""

    // Asks for the settings window at a page, or at the last one with ""
    signal settings(string page)
    // Someone clicked beside the open panel, on the bar
    signal outside()
    // The keyboard moves the control center to its next place, or starts rearranging its boxes
    signal move(int dx, int dy)
    signal rearrange()

    function show(name, screen) { display = screen; open = name }
    function close(name) { if (name === undefined || open == name) open = "" }
    function toggle(name, screen) { open == name && display == screen ? close() : show(name, screen) }
    function isOpen(name, screen) { return open == name && display == screen }
}
