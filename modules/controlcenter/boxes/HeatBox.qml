import QtQuick

import qs.components
import qs.config
import qs.services

// Temperatures: rows of a name and its degrees
Box {
    id: root
    readonly property var rows: [{ name: "Processor", value: Processor.temp, hot: Processor.hot }]
        .concat(Gpu.temp > 0 ? [{ name: "Graphics", value: Gpu.temp, hot: Gpu.temp >= Settings.graphicsHot }] : [])
    onClicked: pageRequested("load")
    contentItem: Item {
        // Below each other, or beside each other in a long box
        Grid {
            id: list
            x: Settings.space3
            width: parent.width - Settings.space3 * 2
            columns: root.w > 3 ? Math.max(1, root.rows.length) : 1
            columnSpacing: Settings.space5
            y: root.h > 1 ? Settings.space3 : (parent.height - height) / 2
            rowSpacing: root.h > 1 ? Settings.space2 : 0
            Repeater {
                model: root.rows
                Item {
                    id: row
                    required property var modelData
                    width: (list.width - (list.columns - 1) * list.columnSpacing) / list.columns
                    height: name.height
                    StyledText { id: name; text: row.modelData.name }
                    StyledText { anchors.right: parent.right; kind: "action"; text: row.modelData.value + " °C"; color: row.modelData.hot ? Colors.plain.errorText : Colors.text }
                }
            }
        }
        StyledText { visible: root.h > 1; x: Settings.space3; y: parent.height - height - Settings.space3; quiet: true; text: "Temperatures" }
    }
}
