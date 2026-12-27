pragma Singleton

import QtQuick
import Quickshell

// Only one large panel is open at a time: a menu of the bar, the control center, or nothing. Each is a name and the
// display it's on
Singleton {
    id: root

    property string open: ""
    property string display: ""

    function show(name, screen) { display = screen; open = name }
    function close(name) { if (name === undefined || open == name) open = "" }
    function toggle(name, screen) { open == name && display == screen ? close() : show(name, screen) }
    function isOpen(name, screen) { return open == name && display == screen }
}
