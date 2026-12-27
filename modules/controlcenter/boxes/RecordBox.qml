import QtQuick

import qs.config
import qs.services

SwitchBox {
    glyph: "record"
    name: on ? "Recording" : "Record"
    detail: w > 1 ? "Screen" : ""
    on: Live.recording
    live: on
    onSwitched: { Shortcuts.triggered("record"); done() }
}
