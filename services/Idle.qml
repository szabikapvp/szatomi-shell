pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

import qs.config

// What happens when nobody is there: the screensaver, then the lock, then the displays go off, and a laptop on battery
// sleeps. A video or anything else that asks for it keeps the computer awake, and so does a recording
Singleton {
    id: root

    readonly property bool awake: Live.recording || Sharing.active
    property bool screensaver: false
    // Seconds instead of minutes, for tests
    property int minute: 60

    // A new monitor for each time, because one that exists doesn't take a new time over
    component After: Variants {
        id: after
        property int minutes
        signal idle(bool nobody)
        model: minutes > 0 && !root.awake ? [Math.max(1, minutes * root.minute)] : []
        IdleMonitor {
            required property int modelData
            timeout: modelData
            respectInhibitors: true
            onIsIdleChanged: after.idle(isIdle)
        }
    }

    After { minutes: Settings.idleScreensaver; onIdle: nobody => root.screensaver = nobody && !Locker.locked }
    After { minutes: Settings.idleLock; onIdle: nobody => { if (nobody) Locker.lock(true) } }
    After { minutes: Settings.idleDisplay; onIdle: nobody => nobody ? Power.displaysOff() : Power.displaysOn() }
    After { minutes: Battery.available && !Battery.pluggedIn ? Settings.idleSleep : 0; onIdle: nobody => { if (nobody) Power.run("sleep") } }

    Connections { target: Locker; function onLockedChanged() { if (Locker.locked) root.screensaver = false } }

    // SLEEP

    // The screen is locked before the computer sleeps, whoever sends it there. It waits for this for a moment
    Process {
        id: guard
        running: !Power.test
        command: ["setpriv", "--pdeathsig", "TERM", Locker.shell + "/scripts/before-sleep.sh", Settings.runtime]
        stdout: SplitParser {
            onRead: line => {
                if (line == "lock" || line == "sleep" && !Locker.foreign) Locker.lock(true)
                else if (line == "wake") Power.displaysOn()
            }
        }
        onExited: again.restart()
    }
    Timer { id: again; interval: 5000; onTriggered: guard.running = !Power.test }

    // A closed lid sends a laptop to sleep by itself. This keeps it from doing so
    Process {
        running: Battery.available && !Settings.lidSleep && !Power.test
        command: ["systemd-inhibit", "--what=handle-lid-switch", "--who=szatomi", "--why=The lid is set to do nothing", "--mode=block", "sleep", "infinity"]
    }
}
