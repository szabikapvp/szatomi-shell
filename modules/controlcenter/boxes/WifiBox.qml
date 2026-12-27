import QtQuick

import qs.components
import qs.config
import qs.services

SwitchBox {
    readonly property bool connected: Network.wifiStatus == "connected"
    glyph: Network.wifiEnabled ? "wifi-1" : "wifi-off"
    name: connected ? Network.networkName : "Wi-Fi"
    detail: connected ? "Wi-Fi" : !Network.wifiEnabled ? "Off" : Network.wifiConnectTarget ? "Connecting" : "Not connected"
    page: "network"
    on: Network.wifiEnabled
    onSwitched: Network.toggleWifi()
    Signal { y: Settings.space3; strength: Network.networkStrength; color: Colors.black.text; visible: Network.wifiStatus == "connected" }
}
