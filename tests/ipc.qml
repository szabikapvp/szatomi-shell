import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
// Lets the test scripts look at values and change made-up ones: qs ipc call test read "Audio.level"
IpcHandler {
    target: "test"
    readonly property var all: ({ Audio, Battery, Notifications, Panels, Popups, Playing, Timers, Network, Keyboard, Bluetooth, Music, Fullscreen, Displays, Shortcuts })
    function read(path: string): string { return String(new Function("s", "return s." + path)(all)) }
    function run(code: string): void { new Function("s", code)(all) }
}
