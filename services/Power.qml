pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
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

    // Not every computer lets the system restart into it
    property bool hasFirmware: false
    Process {
        running: true
        command: ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "CanRebootToFirmwareSetup"]
        stdout: StdioCollector { onStreamFinished: root.hasFirmware = /"(yes|challenge)"/.test(text) }
    }

    // What would be lost. Editors put a mark in the title of a window with changes that aren't saved
    readonly property int unsaved: Hyprland.toplevels.values.filter(window => /^\s*[*●•]|[*●•]\s*$| [●•] /.test(window.title ?? "")).length
    readonly property string warning: Live.recording ? "The screen is being recorded." : unsaved == 1 ? "1 file isn't saved." : unsaved > 1 ? unsaved + " files aren't saved." : ""

    function run(action) {
        if (test) console.log("power action, not run in a test:", action)
        else Quickshell.execDetached(commands[action])
    }

    // They come back with the pointer or a key
    function displaysOff() {
        Devices.rest()
        if (test) console.log("displays off, not done in a test")
        else Quickshell.execDetached(["hyprctl", "eval", `hl.dispatch(hl.dsp.dpms({ action = "off" }))`])
    }

    function displaysOn() {
        Devices.wake()
        if (test) console.log("displays on, not done in a test")
        else Quickshell.execDetached(["hyprctl", "eval", `hl.dispatch(hl.dsp.dpms({ action = "on" }))`])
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
