import QtQuick

import qs.config
import qs.services

// What the launcher runs after ">". They are also found without it. Ones that end everything ask for a second Enter
QtObject {
    readonly property var entries: [
        { words: "lock", glyph: "lock-closed", run: () => Shortcuts.triggered("lock") },
        { words: "sleep", glyph: "weather-moon", more: "suspend", run: () => Power.run("sleep") },
        { words: "restart", glyph: "arrow-clockwise", more: "reboot", sure: "Restart now?", run: () => Power.run("restart") },
        { words: "shut down", glyph: "power", more: "power off", sure: "Shut down now?", run: () => Power.run("off") },
        { words: "log out", glyph: "sign-out", more: "exit session", sure: "Log out now?", run: () => Power.run("logout") },
        { words: "displays off", glyph: "desktop-off", more: "screen monitor", run: () => Power.displaysOff() },
        { words: Settings.dark ? "light mode" : "dark mode", glyph: "dark-theme", more: "theme colors", run: () => Settings.set("dark", !Settings.dark) },
        { words: Settings.doNotDisturb ? "disturb again" : "do not disturb", glyph: "alert-off", more: "quiet notifications", run: () => Settings.set("doNotDisturb", !Settings.doNotDisturb) },
        { words: Audio.isMuted ? "sound on" : "mute", glyph: "speaker-mute", more: "volume silent audio", run: () => Audio.toggleMute() },
        { words: Audio.micMuted ? "microphone on" : "microphone off", glyph: "mic", more: "mute input", run: () => Audio.toggleMicMute() },
        { words: Network.wifiEnabled ? "wi-fi off" : "wi-fi on", glyph: "wifi-1", more: "wifi network internet", there: Network.hasWifi, run: () => Network.toggleWifi() },
        { words: Bluetooth.enabled ? "bluetooth off" : "bluetooth on", glyph: "bluetooth", there: Bluetooth.available, run: () => Bluetooth.toggle() },
        { words: Playing.playing ? "pause" : "play", glyph: "play", more: "music song", there: Playing.there, run: () => Playing.toggle() },
        { words: "next song", glyph: "next", more: "music skip", there: Playing.there, run: () => Playing.next() },
        { words: "screenshot", glyph: "screenshot", more: "picture capture text", run: () => Shortcuts.triggered("screenshot") },
        { words: Live.recording ? "stop recording" : "record the screen", glyph: "record", more: "recording video", run: () => Shortcuts.triggered("record") },
        { words: "pick a color", glyph: "eyedropper", more: "color picker", run: () => Shortcuts.triggered("colorpicker") },
        { words: "clipboard", glyph: "clipboard", more: "copied history paste", run: () => Shortcuts.triggered("clipboard") },
        { words: "emoji", glyph: "emoji", more: "symbols smiley", run: () => Shortcuts.triggered("emoji") },
        { words: "new note", glyph: "note", more: "write notes", run: () => Shortcuts.triggered("note") },
        { words: "music", glyph: "music-note-2", more: "player songs", run: () => Shortcuts.triggered("music") },
        { words: "autoclicker", glyph: "cursor-click", more: "click mouse", run: () => Shortcuts.triggered("autoclicker") },
        { words: "wallpaper", glyph: "image", more: "background picture", run: () => Shortcuts.triggered("wallpaper") },
        { words: "settings", glyph: "settings", more: "preferences options", run: () => Panels.settings("") },
        { words: "rearrange boxes", glyph: "board", more: "board control center edit", stays: true, run: () => Panels.rearrange() },
        { words: "first start", glyph: "sparkle", more: "welcome setup tour", run: () => Shortcuts.triggered("firststart") }
    ].filter(entry => entry.there !== false)

    function search(words) {
        return Apps.byUse(Apps.filter(entries, words, entry => [entry.words, entry.words.replace(/-/g, ""), entry.more ?? ""]).map(entry => Object.assign({ name: entry.words }, entry)), entry => ">" + entry.words)
    }
}
