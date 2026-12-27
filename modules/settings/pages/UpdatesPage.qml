import QtQuick
import Quickshell

import qs.components
import qs.config
import qs.services

Page {
    id: page

    property bool all: false
    property bool detailed: false
    readonly property int few: 12
    readonly property var said: Updates.running ? null : Updates.words()

    Component.onCompleted: if (!Updates.checked) Updates.look()

    Group {
        spacing: Settings.space2
        title: Updates.running ? Updates.progress.text : Updates.count > 0 ? (Updates.count == 1 ? "1 update" : `${Updates.count} updates`) : Updates.looking ? "Looking for updates" : page.said ? page.said.title : Updates.failed ? "Couldn't look for updates" : "Everything is up to date"

        DotRow { visible: Updates.running; count: 16; value: Updates.progress.value }
        Wait { visible: running && due; running: Updates.looking && Updates.count == 0 }
        StyledText {
            visible: text != ""
            width: parent.width
            wrapMode: Text.Wrap
            quiet: true
            text: Updates.running ? "You can go on with your work." + (Updates.shell ? " The bar goes away for a moment when the shell is changed." : "")
                : page.said && page.said.body ? page.said.body
                : Updates.count > 0 ? [Updates.size > 0 ? Storage.said(Updates.size) + " to download." : "", Updates.restarts ? "You have to restart the computer after it." : "You don't have to restart."].filter(one => one).join(" ")
                : Updates.failed ? "There may be no internet." : Updates.checked ? "Looked at " + Qt.locale("en_US").toString(Updates.checked, Settings.timeFormat) : ""
        }
        Flow {
            width: parent.width
            spacing: Settings.space2
            Button { visible: !Updates.running && Updates.count > 0; kind: "main"; text: "Update"; onClicked: Updates.install() }
            Button { visible: !Updates.running && !Updates.looking; text: "Look again"; onClicked: Updates.look() }
            Button { visible: Updates.restartDue && !Updates.running; text: "Restart"; glyph: "power"; onClicked: Shortcuts.triggered("power") }
            Button { visible: Updates.log != "" && (Updates.running || Updates.result != null); text: page.detailed ? "Hide details" : "Details"; onClicked: page.detailed = !page.detailed }
        }
        Rectangle {
            visible: page.detailed && Updates.log != ""
            width: parent.width
            height: Settings.px(220)
            radius: Settings.radiusFloat
            color: Colors.ground
            clip: true
            Scroller {
                id: view
                anchors.fill: parent
                anchors.margins: Settings.space3
                contentHeight: output.height
                // Stays at the end, unless somebody scrolled up
                property bool last: true
                onMovementEnded: last = atYEnd
                onContentHeightChanged: if (last) contentY = Math.max(0, contentHeight - height)
                StyledText { id: output; width: view.width; wrapMode: Text.WrapAnywhere; kind: "mono"; text: Updates.log }
            }
        }
    }

    Group {
        visible: Updates.shell != null && Updates.changes.length > 0 && !Updates.running
        title: "New in " + (Updates.shell?.next ?? "")
        spacing: Settings.space1
        Repeater { model: Updates.changes; StyledText { required property string modelData; width: parent.width; wrapMode: Text.Wrap; text: modelData } }
    }

    Group {
        visible: Updates.count > 0 && !Updates.running
        Repeater {
            model: page.all ? Updates.list : Updates.list.slice(0, page.few)
            SetRow {
                required property var modelData
                required property int index
                line: index > 0
                label: modelData.name
                detail: modelData.from == "aur" ? "From the AUR" : ""
                StyledText { quiet: true; text: `${modelData.old} → ${modelData.next}` }
            }
        }
        Item {
            visible: Updates.count > page.few
            width: parent.width
            height: more.height + Settings.space2
            Button { id: more; anchors.bottom: parent.bottom; text: page.all ? "Show fewer" : `Show all ${Updates.count}`; onClicked: page.all = !page.all }
        }
    }

    Groups { page: "updates" }
}
