pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower

import qs.config

// Going away, and how hard the computer works. In a test desktop nothing real happens, it's only written to the log
Singleton {
    id: root

    readonly property bool test: Quickshell.env("SZATOMI_TEST") != null && Quickshell.env("SZATOMI_TEST") != ""
    readonly property var commands: ({
        sleep: ["systemctl", "suspend"],
        restart: ["systemctl", "reboot"],
        firmware: ["systemctl", "reboot", "--firmware-setup"],
        off: ["systemctl", "poweroff"],
        logout: ["hyprctl", "dispatch", "hl.dsp.exit()"]
    })

    function run(action) {
        if (test) console.log("power action, not run in a test:", action)
        else Quickshell.execDetached(commands[action])
    }

    // They come back with the pointer or a key
    function displaysOff() {
        if (test) console.log("displays off, not done in a test")
        else Quickshell.execDetached(["hyprctl", "eval", `hl.dispatch(hl.dsp.dpms({ action = "off" }))`])
    }

    // PROFILES

    readonly property var profiles: [{ value: "quiet", text: "Quiet" }, { value: "balanced", text: "Balanced" }]
        .concat(PowerProfiles.hasPerformanceProfile ? [{ value: "performance", text: "Performance" }] : [])
    readonly property string profile: ({ [PowerProfile.PowerSaver]: "quiet", [PowerProfile.Performance]: "performance" })[PowerProfiles.profile] ?? "balanced"

    function setProfile(name) {
        if (test) { console.log("power profile, not set in a test:", name); return }
        PowerProfiles.profile = ({ quiet: PowerProfile.PowerSaver, performance: PowerProfile.Performance })[name] ?? PowerProfile.Balanced
    }
}
