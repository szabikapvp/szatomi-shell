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

    // The screen is locked before the computer sleeps, whoever sends it there, and it only sleeps once the lock screen can
    // be seen, so it's also the first thing there when it wakes. Where that took too long, the displays stay off until then
    property bool asked: false
    property bool late: false
    function answer() {
        if (!asked || !Locker.locked && !Locker.foreign) return
        asked = false
        guard.write("go\n")
    }
    function wake() { late = false; hopeful.stop(); Power.displaysOn() }
    Timer { id: hopeful; interval: 2000; onTriggered: root.wake() }
    Connections {
        target: Locker
        function onLockedChanged() { root.answer(); if (Locker.locked && hopeful.running) root.wake() }
    }
    Process {
        id: guard
        running: !Power.test
        command: ["setpriv", "--pdeathsig", "TERM", Locker.shell + "/scripts/before-sleep.sh"]
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                if (line == "lock") Locker.lock(true)
                else if (line == "sleep") {
                    Devices.rest()
                    root.asked = true
                    if (!Locker.foreign) Locker.lock(true)
                    root.answer()
                } else if (line == "late") {
                    root.asked = false
                    root.late = true
                    Power.displaysOff()
                } else if (line == "wake") root.late && !Locker.locked ? hopeful.restart() : root.wake()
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
