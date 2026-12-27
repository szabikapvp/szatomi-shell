import QtQuick
import Quickshell

import qs.components
import qs.config
import qs.services

Page {
    Group {
        title: "After every login"
        StyledText { visible: Autostart.list.length == 0; quiet: true; bottomPadding: Settings.space2; text: "Nothing starts by itself." }
        Repeater {
            model: Autostart.list
            SetRow {
                required property string modelData
                required property int index
                line: index > 0
                label: Defaults.nameOf(modelData)
                Button { glyph: "delete"; tip: "Remove"; onClicked: Autostart.remove(modelData) }
            }
        }
        SetRow {
            line: Autostart.list.length > 0
            label: "Add one"
            Dropdown { width: Settings.wide(200); hint: "Choose an app"; options: DesktopEntries.applications.values.filter(entry => !entry.noDisplay && !Autostart.list.includes(entry.id)).map(entry => ({ value: entry.id, text: entry.name })).sort((a, b) => a.text.localeCompare(b.text)); onPicked: value => Autostart.add(value) }
        }
    }
}
