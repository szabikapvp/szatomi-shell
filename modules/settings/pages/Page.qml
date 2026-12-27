import QtQuick

import qs.config

// A page of the settings, also shown in the control center. Its boxes are 12 px apart
Column {
    // Which one of its things to show, for a page about a single device
    property string subject: ""
    signal opened(string page, string subject)
    signal done()
    spacing: Settings.space3
}
