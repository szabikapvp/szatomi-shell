import QtQuick

import qs.components
import qs.config
import qs.services

Page {
    id: root

    readonly property var connected: Bluetooth.devices.filter(device => device.connected)
    readonly property var known: Bluetooth.devices.filter(device => device.paired && !device.connected)
    readonly property var fresh: Bluetooth.devices.filter(device => !device.paired)
    Component.onCompleted: Bluetooth.startScan()
    Component.onDestruction: Bluetooth.stopScan()

    Group {
        SetRow { label: "Bluetooth"; detail: Bluetooth.available ? "" : "This computer doesn't have it."; Switch { enabled: Bluetooth.available; on: Bluetooth.enabled; onToggle: { Bluetooth.toggle(); looking.restart() } Accessible.name: "Bluetooth" } }
        // The adapter needs a moment before it can look around
        Timer { id: looking; interval: 1500; onTriggered: Bluetooth.startScan() }
    }

    Repeater {
        model: root.connected
        Group {
            id: big
            required property var modelData
            Row {
                width: parent.width
                spacing: Settings.space4
                DotIcon { id: picture; size: 72; name: Bluetooth.deviceIcon(big.modelData) }
                Column {
                    width: parent.width - picture.width - Settings.space4
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Settings.space2
                    StyledText { width: parent.width; elide: Text.ElideRight; kind: "h3"; text: big.modelData.name }
                    Row {
                        visible: big.modelData.batteryAvailable
                        spacing: Settings.space2
                        DotRow { anchors.verticalCenter: parent.verticalCenter; value: big.modelData.battery }
                        StyledText { quiet: true; text: Math.round(big.modelData.battery * 100) + "%" }
                    }
                    Button { text: "Disconnect"; onClicked: Bluetooth.disconnectDevice(big.modelData) }
                }
            }
        }
    }

    component DeviceRow: ListRow {
        id: row
        required property var modelData
        readonly property bool failed: Bluetooth.failedAddress == modelData.address
        x: -Settings.space3
        width: parent.width + Settings.space3 * 2
        glyph: Bluetooth.deviceIcon(modelData)
        text: modelData.name
        detail: failed ? "Couldn't connect. Is it switched on?" : ""
        onClicked: Bluetooth.connectDevice(modelData)
        onRightClicked: (x, y) => { if (modelData.paired) menu.openAt(x, y) }
        Wait { running: Bluetooth.isBusy(row.modelData); anchors.verticalCenter: parent.verticalCenter }
        Menu { id: menu; target: row; entries: [{ icon: "bluetooth", text: "Connect", run: () => Bluetooth.connectDevice(row.modelData) }, { icon: "delete", text: "Forget", danger: true, run: () => Bluetooth.forgetDevice(row.modelData) }] }
    }

    Group {
        visible: Bluetooth.enabled && root.known.length > 0
        title: "Known"
        Repeater { model: root.known; DeviceRow {} }
    }

    Group {
        visible: Bluetooth.enabled
        title: "New"
        Repeater { model: root.fresh; DeviceRow {} }
        // Away from the row above, which can be filled
        Item {
            width: parent.width
            height: search.y + search.height
            Row {
                id: search
                y: root.fresh.length > 0 ? Settings.space3 : 0
                spacing: Settings.space2
                Wait { running: Bluetooth.discovering; anchors.verticalCenter: parent.verticalCenter }
                StyledText { visible: Bluetooth.discovering; anchors.verticalCenter: parent.verticalCenter; quiet: true; text: "Looking for devices" }
                Button { visible: !Bluetooth.discovering; text: "Look again"; onClicked: Bluetooth.startScan() }
            }
        }
    }
}
