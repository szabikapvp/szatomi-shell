import QtQuick

import qs.components
import qs.config
import qs.services

// The first lines of the newest note
Box {
    id: root
    onClicked: { Shortcuts.triggered("note"); done() }
    contentItem: Item {
        StyledText {
            x: Settings.space3
            y: Settings.space3
            width: parent.width - Settings.space3 * 2
            height: root.h > 1 ? word.y - y - Settings.space2 : undefined
            clip: true
            verticalAlignment: Text.AlignTop
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            maximumLineCount: root.h > 1 ? Math.floor(height / Settings.line("bodySm")) : 1
            text: Notes.newest || (root.h > 1 ? "Nothing written yet." : "")
            quiet: Notes.newest == ""
        }
        StyledText { id: word; x: Settings.space3; y: parent.height - height - Settings.space3; quiet: true; text: "Notes" }
    }
}
