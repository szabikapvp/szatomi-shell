import QtQuick

import qs.components
import qs.config
import qs.services

MenuPage {
    id: root

    // The one that wants its password
    property var asking: Network.wifiNetworks.find(network => network.askingPassword) ?? null
    readonly property var networks: Network.wifiNetworks.slice().sort((a, b) => b.active - a.active || b.strength - a.strength)
    Component.onCompleted: Network.rescanWifi()

    Item {
        width: parent.width
        height: title.height
        StyledText { id: title; kind: "h3"; text: Network.hasWifi ? "Wi-Fi" : "Network" }
        Switch { visible: Network.hasWifi; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; on: Network.wifiEnabled; onToggle: Network.toggleWifi(); Accessible.name: "Wi-Fi" }
    }

    StyledText { visible: Network.ethernet; text: "Connected with a cable." }
    StyledText { visible: !Network.ethernet && !Network.hasWifi; quiet: true; text: "No network cable is plugged in." }
    StyledText { visible: Network.hasWifi && !Network.wifiEnabled; quiet: true; text: "Wi-Fi is off." }
    StyledText { visible: Network.wifiEnabled && root.networks.length == 0 && !Network.wifiScanning; quiet: true; text: "No networks around you." }

    Scroller {
        id: list
        visible: Network.wifiEnabled && root.networks.length > 0
        x: -Settings.space3
        width: parent.width + Settings.space3 * 2
        // Half a row at the end says there is more
        height: Math.min(rows.height, Settings.row * 6.5)
        contentHeight: rows.height

        Column {
            id: rows
            width: parent.width
            Repeater {
                model: root.networks
                Column {
                    id: entry
                    required property var modelData
                    width: rows.width
                    ListRow {
                        width: parent.width
                        glyph: Network.strengthIcon(entry.modelData.strength)
                        text: entry.modelData.ssid
                        on: entry.modelData.active
                        onClicked: entry.modelData.active ? Network.disconnectWifiNetwork() : Network.connectToWifiNetwork(entry.modelData)
                        Wait { anchors.verticalCenter: parent.verticalCenter; running: Network.wifiConnectTarget == entry.modelData }
                        Icon { visible: entry.modelData.isSecure && !entry.modelData.active; anchors.verticalCenter: parent.verticalCenter; name: "lock-closed" }
                    }
                    Item {
                        visible: entry.modelData.askingPassword
                        width: parent.width
                        height: password.height + Settings.space2 * 2
                        Field {
                            id: password
                            x: Settings.space3
                            y: Settings.space2
                            width: parent.width - Settings.space3 * 2
                            secret: true
                            hint: "Password"
                            onVisibleChanged: if (visible) forceActiveFocus()
                            onAccepted: Network.changePassword(entry.modelData, text)
                        }
                    }
                }
            }
        }
    }

    Button { width: parent.width; text: "Network settings"; onClicked: { Panels.close(); Shortcuts.triggered("network") } }
}
