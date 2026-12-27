import QtQuick

import qs.config
import qs.services

SwitchBox {
    glyph: Bluetooth.connectedDevice && w > 1 ? Bluetooth.deviceIcon(Bluetooth.connectedDevice) : "bluetooth"
    name: Bluetooth.connectedDevice?.name ?? "Bluetooth"
    detail: Bluetooth.connectedDevice ? (Bluetooth.connectedDevice.batteryAvailable ? Math.round(Bluetooth.connectedDevice.battery * 100) + "%" : "Bluetooth") : Bluetooth.enabled ? "On" : "Off"
    page: "bluetooth"
    on: Bluetooth.enabled
    onSwitched: Bluetooth.toggle()
}
