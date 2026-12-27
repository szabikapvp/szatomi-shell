import QtQuick

import qs.components
import qs.config
import qs.services

Page {
    Groups { page: "notifications"; only: ["Notifications"] }
    Group {
        id: apps
        // Everyone who has said something since the start, and the quiet ones
        readonly property var names: [...new Set(Notifications.all.map(entry => entry.app).concat(Array.from(Settings.mutedApps)))].filter(name => name != "").sort((a, b) => a.localeCompare(b))
        title: "Apps"
        StyledText { visible: apps.names.length == 0; width: parent.width; wrapMode: Text.Wrap; quiet: true; text: "Apps are listed here once they have sent something." }
        Repeater {
            model: apps.names
            SetRow {
                required property string modelData
                required property int index
                readonly property bool quiet: Settings.mutedApps.includes(modelData)
                line: index > 0
                label: modelData
                detail: quiet ? "Only in the list" : ""
                Switch { on: !parent.parent.quiet; Accessible.name: modelData; onToggle: Settings.set("mutedApps", on ? Array.from(Settings.mutedApps).concat([modelData]) : Array.from(Settings.mutedApps).filter(name => name != modelData)) }
            }
        }
    }
    Groups { page: "notifications"; only: ["Sounds"] }
}
