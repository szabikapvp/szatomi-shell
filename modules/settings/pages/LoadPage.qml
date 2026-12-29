import QtQuick

import qs.components
import qs.config
import qs.services

// How hard the computer works, and which programs are the reason
Page {
    id: root
    Component.onCompleted: Disk.watchers++
    Component.onDestruction: Disk.watchers--

    component Chart: Group {
        id: chart
        property int number
        property string name
        property string more: ""
        property var values: []
        spacing: Settings.space2
        Item {
            width: parent.width
            height: value.height
            Row {
                id: value
                StyledText { kind: "num"; text: chart.number }
                StyledText { kind: "num"; quiet: true; text: "%" }
            }
            StyledText { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; quiet: true; text: chart.more }
        }
        DotChart { width: parent.width; values: chart.values }
        StyledText { quiet: true; text: chart.name }
    }

    Chart { name: "Processor"; number: Processor.usage; values: Processor.history; more: Processor.temp > 0 ? Processor.temp + " °C" : "" }
    Chart { name: "Memory"; number: Memory.usage; values: Memory.history; more: `${Memory.usedGb.toFixed(1)} of ${Memory.totalGb.toFixed(1)} GB` }
    Chart { visible: Gpu.supported; name: "Graphics"; number: Gpu.usage; values: Gpu.history; more: Gpu.temp > 0 ? Gpu.temp + " °C" : "" }

    Group {
        title: "Busiest programs"
        Wait { running: Disk.programs.length == 0 }
        Repeater {
            model: Disk.programs.slice(0, 6)
            Item {
                id: program
                required property var modelData
                width: parent.width
                height: Settings.row
                readonly property int spare: (height - numbers.height) / 2
                StyledText { anchors.verticalCenter: parent.verticalCenter; width: parent.width - numbers.width - Settings.space2; elide: Text.ElideRight; text: program.modelData.name }
                Row {
                    id: numbers
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Settings.space3
                    StyledText { width: Settings.wide(56); horizontalAlignment: Text.AlignRight; quiet: true; text: program.modelData.memory >= 1 ? program.modelData.memory.toFixed(1) + " GB" : Math.round(program.modelData.memory * 1000) + " MB" }
                    StyledText { width: Settings.wide(36); horizontalAlignment: Text.AlignRight; text: Math.round(program.modelData.cpu) + "%" }
                }
            }
        }
    }
}
