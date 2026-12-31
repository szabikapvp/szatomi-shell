.pragma library

// Every setting there is: its stock value, which page and group it's on, and what it accepts. A setting that isn't here
// can't be saved. Stock values are the guidebook's.
//
// Types:
//   bool      switch
//   choice    one of options, each { value, text }
//   int       whole number from min to max
//   text      free text up to 200 characters
//   format    a Qt date or time format
//   path      a file or folder, ~ allowed
//   color     #rrggbb
//   shortcut  a key combo or mouse button the way Hyprland binds it, "" for none
//   data      anything else, checked by whoever uses it
// hidden settings are saved like the rest, but a page of their own or no page at all shows them.

function pick() {
    return Array.from(arguments).map(option => typeof option === "object" ? option : { value: option, text: String(option) })
}

const shortcut = (key, value, icon, label, description) =>
    ({ key: key, value: value, page: "shortcuts", group: "Shell", icon: icon, label: label, description: description, type: "shortcut" })

const sound = (key, label) =>
    ({ key: "sound" + key, value: true, page: "notifications", group: "Sounds", label: label, type: "bool", needs: "sounds" })

// The pages of the settings, in their order. `part` leaves a little space between looks, hardware and system
var pages = [
    { id: "theme", name: "Theme", icon: "color", words: ["dark", "light", "accent", "size", "scale", "corners", "appearance"] },
    { id: "wallpaper", name: "Wallpaper", icon: "image", words: ["background", "picture"] },
    { id: "fonts", name: "Fonts", icon: "text-font", words: ["install font"] },
    { id: "displays", name: "Displays", icon: "desktop", words: ["monitor", "screen", "resolution"] },
    { id: "bar", name: "Bar", icon: "panel-bottom", words: ["status icons"] },
    { id: "controlcenter", name: "Control center", icon: "board", words: ["boxes", "servers"] },
    { id: "launcher", name: "Launcher", icon: "search", words: ["search", "assistant", "projects"] },
    { id: "animations", name: "Animations", icon: "play-circle", words: ["motion", "speed", "less movement"] },
    { id: "notifications", name: "Notifications", icon: "alert", words: ["do not disturb", "sounds"] },
    { id: "lock", name: "Lock and login", icon: "lock-closed", words: ["screensaver", "idle", "password"] },
    { id: "network", name: "Wi-Fi", icon: "wifi-1", words: ["network", "internet", "cable"], part: 1 },
    { id: "bluetooth", name: "Bluetooth", icon: "bluetooth", words: ["headphones", "devices"], part: 1 },
    { id: "audio", name: "Audio", icon: "speaker-2", words: ["sound", "volume", "microphone", "output", "mixer", "apps", "music"], part: 1 },
    { id: "input", name: "Input", icon: "keyboard", words: ["mouse", "touchpad", "layout", "pointer"], part: 1 },
    { id: "shortcuts", name: "Shortcuts", icon: "keyboard-shift", words: ["keys", "keyboard"], part: 1 },
    { id: "power", name: "Battery and power", icon: "battery-5", words: ["sleep", "performance", "energy"], part: 1 },
    { id: "storage", name: "Storage", icon: "hard-drive", words: ["disk", "space"], part: 1 },
    { id: "defaults", name: "Default apps", icon: "apps", words: ["browser", "open with"], part: 2 },
    { id: "autostart", name: "Apps that start by themselves", icon: "rocket", words: ["autostart", "startup"], part: 2 },
    { id: "datetime", name: "Date and time", icon: "clock", words: ["calendar", "week", "format"], part: 2 },
    { id: "updates", name: "Updates", icon: "arrow-sync", words: ["version", "upgrade"], part: 2 },
    { id: "about", name: "About", icon: "info", words: ["computer", "system", "version"], part: 2 }
]

var entries = [
    // THEME
    { key: "dark", value: true, page: "theme", group: "Colors", label: "Mode", type: "choice", drawn: true, options: pick({ value: false, text: "Light", draw: { dark: false } }, { value: true, text: "Dark", draw: { dark: true } }) },
    { key: "accent", value: "#d71921", page: "theme", group: "Colors", label: "Accent", description: "What is live, today and the control center button. Errors stay red.", type: "color", colors: ["#d71921", "#e2622b", "#c98a00", "#1f8a4c", "#1d6fd1", "#7a4bd6", "#c2408f", "#6b6a66"] },
    { key: "themeApps", value: true, page: "theme", group: "Colors", label: "Other apps follow", description: "Files, the terminal and GTK apps get the same colors and font.", type: "bool" },
    { key: "scale", value: 100, page: "theme", group: "Size", label: "Size", description: "Makes everything in the shell larger or smaller.", type: "choice", options: pick(...[75, 100, 125, 150, 175, 200].map(value => ({ value: value, text: value + "%" }))) },
    { key: "textScale", value: 100, page: "theme", group: "Size", label: "Text", type: "choice", options: pick(...[100, 115, 130, 150].map(value => ({ value: value, text: value + "%" }))) },
    { key: "corners", value: "normal", page: "theme", group: "Shape", label: "Corners", type: "choice", drawn: true, options: pick({ value: "small", text: "Small", draw: { corner: 0.5 } }, { value: "normal", text: "Normal", draw: { corner: 1 } }, { value: "large", text: "Large", draw: { corner: 1.3 } }) },
    { key: "dimWindows", value: true, page: "theme", group: "Windows", label: "Darken other windows", description: "Windows you aren't using get darker.", type: "bool" },
    { key: "titleBars", value: true, page: "theme", group: "Windows", label: "Title bars on floating windows", type: "bool" },
    { key: "pointerSize", value: 24, page: "theme", group: "Pointer", label: "Pointer size", type: "choice", options: pick(16, 24, 32, 48) },

    // WALLPAPER
    { key: "wallpaper", value: "ascii", page: "wallpaper", label: "Wallpaper", type: "text", hidden: true },
    { key: "wallpapers", value: ({}), page: "wallpaper", label: "Wallpapers of single displays", type: "data", hidden: true },
    { key: "wallpaperFolder", value: "~/Pictures/wallpapers", page: "wallpaper", group: "Pictures", label: "Folder", description: "Where your own pictures are.", type: "path" },
    { key: "wallpaperWidgets", value: [], page: "wallpaper", label: "Widgets", type: "data", hidden: true },

    // DISPLAYS
    { key: "mainDisplay", value: "", page: "displays", label: "Main display", type: "text", hidden: true },
    { key: "brightnessMin", value: 5, page: "displays", label: "Lowest brightness", type: "int", min: 1, max: 30, hidden: true },

    // BAR
    { key: "barPosition", value: "bottom", page: "bar", group: "Place", label: "Position", type: "choice", drawn: true, options: pick({ value: "top", text: "Top", draw: { top: true } }, { value: "bottom", text: "Bottom", draw: { top: false } }) },
    { key: "barFloating", value: false, page: "bar", group: "Place", label: "Floating", description: "Leaves a little space between the bar and the edge of the screen.", type: "bool" },
    { key: "barEverywhere", value: false, page: "bar", group: "Place", label: "On every display", description: "Otherwise it is only on the main one.", type: "bool" },
    { key: "barMusic", value: true, page: "bar", group: "What it shows", label: "Music", type: "bool" },
    { key: "barTray", value: true, page: "bar", group: "What it shows", label: "Apps in the background", type: "bool" },
    { key: "barWifi", value: true, page: "bar", group: "What it shows", label: "Network", type: "bool" },
    { key: "barBluetooth", value: false, page: "bar", group: "What it shows", label: "Bluetooth", type: "bool" },
    { key: "barVolume", value: true, page: "bar", group: "What it shows", label: "Volume", type: "bool" },
    { key: "barBattery", value: true, page: "bar", group: "What it shows", label: "Battery", type: "bool" },
    { key: "barLanguage", value: false, page: "bar", group: "What it shows", label: "Keyboard language", type: "bool" },
    { key: "barDate", value: true, page: "bar", group: "What it shows", label: "Date", type: "bool" },

    // CONTROL CENTER
    { key: "controlCenterColumns", value: 4, page: "controlcenter", group: "Board", label: "Width", description: "In boxes. What no longer fits waits below the board.", type: "choice", options: pick(3, 4, 5) },
    { key: "servers", value: [], page: "controlcenter", label: "Your servers", type: "data", hidden: true },

    // LAUNCHER
    { key: "launcherSuggestions", value: true, page: "launcher", group: "Before you type", label: "Suggestions", description: "What you use at this time of day. It is only stored on this computer.", type: "bool" },
    { key: "launcherFiles", value: true, page: "launcher", group: "What it finds", label: "Files and folders", type: "bool" },
    { key: "projectFolder", value: "~/Dev", page: "launcher", group: "What it finds", label: "Projects", description: "Folders with git in here can be opened in the terminal.", type: "path" },
    { key: "assistant", value: true, page: "launcher", group: "Assistant", label: "Assistant", description: "Answers questions on your own computer. Nothing you ask leaves it.", type: "bool" },
    { key: "assistantModel", value: "", page: "launcher", label: "Model", type: "text", hidden: true },

    // ANIMATIONS
    { key: "animationSpeed", value: "normal", page: "animations", group: "Movement", label: "Speed", type: "choice", options: pick({ value: "slow", text: "Slower" }, { value: "normal", text: "Normal" }, { value: "fast", text: "Faster" }) },
    { key: "lessMotion", value: false, page: "animations", group: "Movement", label: "Less movement", description: "Things fade in where they belong, and nothing travels.", type: "bool" },

    // NOTIFICATIONS
    { key: "doNotDisturb", value: false, page: "notifications", group: "Notifications", label: "Do not disturb", description: "Notifications wait above the clock. Timers and a low battery still come through.", type: "bool" },
    { key: "mutedApps", value: [], page: "notifications", label: "Quiet apps", type: "data", hidden: true },
    { key: "sounds", value: true, page: "notifications", group: "Sounds", label: "Sounds", type: "bool" },
    sound("Notification", "A notification"),
    sound("Urgent", "An urgent notification"),
    sound("Timer", "A timer that ends"),
    sound("Screenshot", "A screenshot"),
    sound("Charger", "The charger"),
    sound("LowBattery", "A low battery"),
    sound("Devices", "A device coming or going"),
    sound("Recording", "Recording"),
    sound("Lock", "Locking and unlocking"),
    sound("Startup", "Startup"),

    // LOCK AND LOGIN
    { key: "idleScreensaver", value: 5, page: "lock", group: "When nobody is there", label: "Screensaver", type: "choice", options: minutes(0, 2, 5, 10, 15, 30) },
    { key: "idleLock", value: 10, page: "lock", group: "When nobody is there", label: "Lock", type: "choice", options: minutes(0, 5, 10, 15, 30, 60) },
    { key: "idleDisplay", value: 15, page: "lock", group: "When nobody is there", label: "Display off", type: "choice", options: minutes(0, 5, 10, 15, 30, 60) },
    { key: "idleSleep", value: 30, page: "lock", group: "When nobody is there", label: "Sleep on battery", description: "Never while it's plugged in.", type: "choice", options: minutes(0, 15, 30, 60, 120), laptop: true },
    { key: "lidSleep", value: true, page: "lock", group: "When nobody is there", label: "Sleep when the lid closes", type: "bool", laptop: true },
    { key: "lockCommand", value: "", page: "lock", label: "Another program that locks the screen", type: "text", hidden: true },
    { key: "startupPicture", value: true, page: "lock", group: "Startup", label: "Logo at startup", type: "bool" },

    // AUDIO
    { key: "musicFolder", value: "~/Music", page: "audio", group: "Music", label: "Music folder", description: "Every song in it is in the player.", type: "path" },

    // INPUT
    { key: "keyboardLayout", value: "", page: "input", group: "Keyboard", label: "Language", description: "Codes like us or hu, with a comma between them.", type: "text" },
    { key: "pointerSpeed", value: 0, page: "input", group: "Mouse", label: "Pointer speed", type: "int", min: -10, max: 10, unit: "" },
    { key: "pointerAcceleration", value: true, page: "input", group: "Mouse", label: "Acceleration", description: "The pointer goes further when you move faster.", type: "bool" },
    { key: "naturalScroll", value: true, page: "input", group: "Touchpad", label: "Natural scrolling", description: "Content follows your fingers.", type: "bool", touchpad: true },
    { key: "tapToClick", value: true, page: "input", group: "Touchpad", label: "Tap to click", type: "bool", touchpad: true },

    // SHORTCUTS
    shortcut("shortcutControlCenter", "SUPER + SUPER_L", "options", "Control center", "Type in it to start or find something."),
    shortcut("shortcutOverview", "SUPER + TAB", "grid", "Overview of all windows"),
    shortcut("shortcutWorkspaces", "ALT + TAB", "layer", "Switch workspace", "Hold it, and let go on the one you want."),
    shortcut("shortcutClipboard", "SUPER + V", "clipboard", "Clipboard"),
    shortcut("shortcutEmoji", "SUPER + period", "emoji", "Emoji and symbols"),
    shortcut("shortcutScreenshot", "SUPER + SHIFT + S", "screenshot", "Screenshot"),
    shortcut("shortcutRecord", "SUPER + SHIFT + R", "record", "Record the screen"),
    shortcut("shortcutColorPicker", "SUPER + SHIFT + C", "eyedropper", "Color picker"),
    shortcut("shortcutNote", "SUPER + N", "note", "Quick note"),
    shortcut("shortcutTimer", "SUPER + T", "timer", "Timer"),
    shortcut("shortcutNotification", "SUPER + SHIFT + N", "alert", "Go to the notification"),
    shortcut("shortcutMusic", "SUPER + M", "music-note-2", "Music"),
    shortcut("shortcutAutoClicker", "SUPER + A", "cursor", "Autoclicker"),
    shortcut("shortcutAutoClickerToggle", "SUPER + SHIFT + A", "cursor", "Start or stop clicking"),
    shortcut("shortcutSettings", "SUPER + I", "settings", "Settings"),
    shortcut("shortcutWallpaper", "SUPER + W", "image-multiple", "Wallpaper"),
    shortcut("shortcutDisplays", "SUPER + O", "desktop", "Displays"),
    shortcut("shortcutLock", "SUPER + L", "lock-closed", "Lock"),
    shortcut("shortcutPower", "SUPER + ESCAPE", "power", "Power menu"),

    // APPS THAT START BY THEMSELVES
    { key: "autostart", value: [], page: "autostart", label: "Apps", type: "data", hidden: true },

    // DATE AND TIME
    { key: "timeFormat", value: "HH:mm", page: "datetime", group: "Clock", label: "Time", type: "choice", options: pick({ value: "HH:mm", text: "21:45" }, { value: "h:mm AP", text: "9:45 PM" }) },
    { key: "dateFormat", value: "MMM d, dddd", page: "datetime", group: "Clock", label: "Date", type: "choice", options: pick({ value: "MMM d, dddd", text: "Dec 25, Friday" }, { value: "dddd, d MMM", text: "Friday, 25 Dec" }, { value: "yyyy-MM-dd", text: "2026-12-25" }, { value: "dd/MM ddd", text: "25/12 Fri" }) },
    { key: "firstWeekday", value: 1, page: "datetime", group: "Calendar", label: "First day of the week", type: "choice", options: pick({ value: 1, text: "Monday" }, { value: 0, text: "Sunday" }, { value: 6, text: "Saturday" }) },

    // UPDATES
    { key: "updateChecks", value: true, page: "updates", group: "Looking for updates", label: "Look for updates", description: "At login and every 6 hours. Nothing installs by itself.", type: "bool" },

    // NOT ON A PAGE
    { key: "firstStartDone", value: false, label: "First start", type: "bool", hidden: true },
    { key: "updateTold", value: "", label: "Version that was announced", type: "text", hidden: true }
]

function minutes() {
    return Array.from(arguments).map(value => ({ value: value, text: value == 0 ? "Never" : value < 60 ? value + " min" : value / 60 + " h" }))
}

const byKey = {}
entries.forEach(entry => byKey[entry.key] = entry)

function find(key) {
    return byKey[key] ?? null
}

// Modifiers, then one key: a name like I, F5 or Page_Up, or code:N for a raw keycode
const shortcutPattern = /^((SUPER|CTRL|ALT|SHIFT) \+ )*([A-Za-z0-9_]+|(code|mouse):[0-9]+)$/

// The value made safe for its setting, or undefined when there's nothing usable to make of it
function sanitize(entry, value) {
    switch (entry.type) {
        case "bool": return typeof value === "boolean" ? value : undefined
        case "choice": return entry.options.some(option => option.value === value) ? value : undefined
        case "int": return typeof value === "number" && isFinite(value) ? Math.max(entry.min, Math.min(entry.max, Math.round(value))) : undefined
        case "text": return typeof value === "string" ? value.trim().slice(0, 1000) : undefined
        case "format":
        case "path": return typeof value === "string" && value.trim() !== "" ? value.trim() : undefined
        case "color": return typeof value === "string" && /^#[0-9a-f]{6}$/i.test(value) ? value.toLowerCase() : undefined
        case "shortcut": return typeof value === "string" && (value === "" || shortcutPattern.test(value)) ? value : undefined
        case "data": return value === null || value === undefined ? undefined : value
    }
    return undefined
}
