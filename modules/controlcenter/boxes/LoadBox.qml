import QtQuick

import qs.components
import qs.config
import qs.services

// Processor, memory and graphics next to each other
Box {
    id: root
    onClicked: pageRequested("load")
    contentItem: Item {
        Row {
            x: Settings.space3
            y: root.h > 1 ? Settings.space3 : (parent.height - height) / 2
            spacing: Settings.space3
            Repeater {
                model: [{ name: "Processor", value: Processor.usage, history: Processor.history }, { name: "Memory", value: Memory.usage, history: Memory.history }]
                    .concat(Gpu.supported ? [{ name: "Graphics", value: Gpu.usage, history: Gpu.history }] : [])
                Column {
                    id: part
                    required property var modelData
                    width: (root.width - Settings.space3 * (Gpu.supported ? 4 : 3)) / (Gpu.supported ? 3 : 2)
                    height: root.h > 1 ? root.height - Settings.space3 * 2 : implicitHeight
                    Row {
                        StyledText { kind: "h2"; text: part.modelData.value }
                        StyledText { kind: "h2"; quiet: true; text: "%" }
                    }
                    Item { visible: root.h > 1; width: 1; height: part.height - y - chart.height - word.height - Settings.space2 }
                    DotChart { id: chart; visible: root.h > 1; width: parent.width; values: part.modelData.history }
                    Item { visible: root.h > 1; width: 1; height: Settings.space2 }
                    StyledText { id: word; quiet: true; text: part.modelData.name }
                }
            }
        }
    }
}
