import QtQuick

import qs.components
import qs.config
import qs.services

Page {
    Component.onCompleted: Assistant.look()
    Groups { page: "launcher" }
    Group {
        visible: Settings.assistant
        SetRow {
            label: "Model"
            detail: Assistant.progress >= 0 ? `Getting it, ${Math.round(Assistant.progress * 100)}%` : Assistant.ready ? "It is here and ready." : "It isn't on this computer yet." + (Assistant.size ? ` The download is ${Assistant.size}.` : "")
            changed: Settings.assistantModel != ""
            normal: "gemma3:4b"
            onReset: Settings.reset("assistantModel")
            Row {
                spacing: Settings.space2
                Field { id: model; width: Settings.wide(160); text: Settings.assistantModel; hint: "gemma3:4b"; onAccepted: { Settings.set("assistantModel", text); Assistant.look() } }
                Button { visible: !Assistant.ready && Assistant.progress < 0; text: "Get it"; onClicked: Assistant.get() }
                Wait { running: Assistant.progress >= 0; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
}
