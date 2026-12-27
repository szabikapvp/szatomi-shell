pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower

import qs.config

// Every battery combined into one, as UPower reports it. UPower hands out the device before it has read it,
// with everything at 0, so nothing should be shown until it's available
Singleton {
    id: root

    // A made-up battery for the test desktop: { ready, isPresent, percentage, state, timeToEmpty, timeToFull }
    property var made: null
    readonly property var device: made ?? UPower.displayDevice
    readonly property bool available: device.ready && device.isPresent

    // UPower's percentage runs from 0 to 1
    readonly property int level: Math.round(device.percentage * 100)
    readonly property bool pluggedIn: made ? made.state != UPowerDeviceState.Discharging : !UPower.onBattery
    readonly property bool charging: device.state == UPowerDeviceState.Charging
    readonly property bool full: device.state == UPowerDeviceState.FullyCharged
    readonly property bool low: !pluggedIn && level <= Settings.batteryLow

    // Seconds until full while charging, until empty otherwise. 0 while UPower is still estimating
    readonly property real timeLeft: charging ? device.timeToFull : device.timeToEmpty

    readonly property bool critical: !pluggedIn && level <= Settings.batteryCritical

    readonly property string status: {
        if (full) return "Fully charged"
        if (charging) return timeLeft > 0 ? "Full in " + duration(timeLeft) : "Charging"
        if (pluggedIn) return "Plugged in"
        return timeLeft > 0 ? "About " + duration(timeLeft) + " left" : ""
    }

    function duration(seconds) {
        const minutes = Math.max(1, Math.round(seconds / 60))
        const hours = Math.floor(minutes / 60)
        if (hours == 0) return minutes + " min"
        return minutes % 60 == 0 ? hours + " h" : hours + " h " + minutes % 60 + " min"
    }

    function longDuration(seconds) {
        const minutes = Math.max(1, Math.round(seconds / 60))
        const count = (number, word) => number + " " + word + (number == 1 ? "" : "s")
        return minutes < 60 ? count(minutes, "minute") : count(Math.round(minutes / 60), "hour")
    }
}
