import QtQuick
import Quickshell

import qs.components
import qs.config
import qs.services

Page {
    Component.onCompleted: Storage.refresh()
    Repeater {
        model: Storage.disks
        Group {
            id: disk
            required property var modelData
            spacing: Settings.space2
            title: modelData.name
            DotRow { count: 20; value: disk.modelData.used / Math.max(1, disk.modelData.total) }
            StyledText { quiet: true; text: `${Storage.said(disk.modelData.total - disk.modelData.used)} free of ${Storage.said(disk.modelData.total)}` }
        }
    }
    Group {
        title: "Largest in your folder"
        Wait { visible: running; running: Storage.measuring && Storage.folders.length == 0 }
        Repeater {
            model: Storage.folders
            ListRow { required property var modelData; x: -Settings.space3; width: parent.width + Settings.space3 * 2; glyph: "folder"; text: modelData.name; side: Storage.said(modelData.size); onClicked: Quickshell.execDetached(["xdg-open", modelData.path]) }
        }
    }
    Group {
        SetRow {
            label: "Trash"
            detail: Storage.trash > 0 ? Storage.said(Storage.trash) + ". Hold the button to delete it for good." : "It is empty."
            HoldButton { visible: Storage.trash > 0; text: "Empty"; onConfirmed: Storage.emptyTrash() }
        }
    }
}
