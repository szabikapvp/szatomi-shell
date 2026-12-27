import QtQuick

import qs.components
import qs.config
import qs.services

Page {
    Component.onCompleted: Defaults.refresh()
    Group {
        title: "What opens"
        Repeater {
            model: Defaults.kinds.filter(kind => Defaults.able[kind.id]?.length > 0)
            SetRow {
                required property var modelData
                required property int index
                line: index > 0
                label: modelData.name
                Dropdown {
                    width: Settings.wide(200)
                    options: Defaults.able[modelData.id].map(id => ({ value: id, text: Defaults.nameOf(id) })).sort((a, b) => a.text.localeCompare(b.text))
                    current: Defaults.current[modelData.id] ?? ""
                    hint: "Choose"
                    onPicked: value => Defaults.set(modelData, value)
                }
            }
        }
    }
}
