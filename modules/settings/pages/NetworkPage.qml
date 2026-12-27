import QtQuick

import qs.components
import qs.config
import qs.services

Page {
    id: root

    readonly property var networks: Network.wifiNetworks.slice().sort((a, b) => b.active - a.active || b.strength - a.strength)
    Component.onCompleted: Network.rescanWifi()
    // The list goes stale while you walk around
    Timer { interval: 15000; repeat: true; running: true; onTriggered: Network.rescanWifi() }

    Group {
        visible: Network.ethernet || !Network.hasWifi
        SetRow { label: "Cable"; detail: Network.ethernet ? "" : "There's no Wi-Fi in this computer."; StyledText { quiet: true; text: Network.ethernet ? "Connected" : "Not connected" } }
    }

    Group {
        visible: Network.hasWifi
        SetRow { label: "Wi-Fi"; Switch { on: Network.wifiEnabled; onToggle: Network.toggleWifi(); Accessible.name: "Wi-Fi" } }
    }

    Group {
        visible: Network.hasWifi && Network.wifiEnabled
        title: "Networks"

        StyledText { visible: root.networks.length == 0; quiet: true; text: Network.wifiScanning ? "Looking around" : "No networks around you." }

        Repeater {
            model: root.networks
            Column {
                id: entry
                required property var modelData
                property bool open: modelData.askingPassword
                // Asked again after an answer means the answer was wrong
                property bool tried: false
                x: -Settings.space3
                width: parent.width + Settings.space3 * 2

                ListRow {
                    id: row
                    width: parent.width
                    text: entry.modelData.ssid
                    lead: Signal { strength: entry.modelData.strength; color: row.ink }
                    on: entry.modelData.active
                    side: entry.modelData.active ? (Network.wifiStatus == "limited" ? "No internet" : "Connected") : entry.modelData.isSecure ? "" : "Open"
                    onClicked: {
                        if (entry.modelData.active) Network.disconnectWifiNetwork()
                        else if (entry.open) entry.open = false
                        else Network.connectToWifiNetwork(entry.modelData)
                    }
                    Wait { running: Network.wifiConnectTarget == entry.modelData; anchors.verticalCenter: parent.verticalCenter }
                }

                Column {
                    visible: entry.open
                    x: Settings.space3
                    width: parent.width - Settings.space3 * 2
                    topPadding: Settings.space2
                    bottomPadding: Settings.space2
                    spacing: Settings.space2
                    Field {
                        id: password
                        width: parent.width
                        secret: true
                        hint: "Password"
                        problem: entry.tried && entry.modelData.askingPassword ? "The password is wrong." : ""
                        onVisibleChanged: if (visible) forceActiveFocus()
                        onAccepted: { entry.tried = true; Network.changePassword(entry.modelData, text) }
                    }
                    Button { kind: "main"; text: "Connect"; enabled: password.text.length >= 8; onClicked: password.accepted() }
                }
            }
        }
    }
}
