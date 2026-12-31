import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
// Lets the test scripts look at values and change made-up ones: qs ipc call test read "Audio.level"
IpcHandler {
    target: "test"
    readonly property var all: ({ Apps, AutoClicker, Audio, Battery, Notifications, Panels, Popups, Playing, Timers, Network, Keyboard, Bluetooth, Music, Fullscreen, Displays, Devices, Shortcuts, Processor, Memory, Gpu, Disk, Launcher, Assistant, Projects, Habits, Servers, Notes, Brightness, Settings, System, FontFiles, Defaults, Autostart, Storage, Updates, Capture, Recorder, Sounds, Spaces, Clipboard, Tray, Passwords, Sharing, Scene, Wallpaper, Locker, Idle, Power })
    function read(path: string): string { return String(new Function("s", "return s." + path)(all)) }
    function run(code: string): void { new Function("s", code)(all) }
}
