pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// The assistant: a model that runs on this computer with Ollama. It only gets the question and a few facts about the
// computer, and it only answers. What it suggests is a row you press Enter on, from a list of harmless commands
Singleton {
    id: root

    // Small enough for a graphics card with 8 GB, and it speaks many languages
    readonly property string model: Settings.assistantModel || "gemma3:4b"
    readonly property string size: Settings.assistantModel ? "" : "3.3 GB"
    readonly property string address: "http://127.0.0.1:11434"

    property bool installed: false
    property bool ready: false
    // How far the download is, 0 to 1, or -1 while nothing is downloaded
    property real progress: -1

    property string question: ""
    property string answer: ""
    property string problem: ""
    property var suggestion: null
    property bool thinking: false
    property var talk: []

    // What it may suggest, by the words it writes. Only what this computer has and what would change something
    readonly property var actions: Object.keys(all).filter(name => all[name].there !== false).reduce((some, name) => Object.assign(some, { [name]: all[name] }), {})
    readonly property var all: ({
        "quiet": { text: "Switch to quiet", glyph: "battery-saver", verb: "Switch", there: Battery.available, run: () => Power.setProfile("quiet") },
        "do not disturb": { text: "Do not disturb", glyph: "alert-off", verb: "Turn on", there: !Settings.doNotDisturb, run: () => Settings.set("doNotDisturb", true) },
        "dark": { text: "Dark mode", glyph: "dark-theme", verb: "Switch", there: !Settings.dark, run: () => Settings.set("dark", true) },
        "light": { text: "Light mode", glyph: "dark-theme", verb: "Switch", there: Settings.dark, run: () => Settings.set("dark", false) },
        "mute": { text: "Mute the sound", glyph: "speaker-mute", verb: "Mute", there: !Audio.isMuted, run: () => { if (!Audio.isMuted) Audio.toggleMute() } },
        "displays": { text: "Open display settings", glyph: "desktop", verb: "Open", run: () => Panels.settings("displays") },
        "audio": { text: "Open sound settings", glyph: "speaker-2", verb: "Open", run: () => Panels.settings("audio") },
        "network": { text: "Open network settings", glyph: "wifi-1", verb: "Open", run: () => Panels.settings("network") },
        "storage": { text: "Open storage", glyph: "hard-drive", verb: "Open", run: () => Panels.settings("storage") },
        "updates": { text: "Open updates", glyph: "arrow-sync", verb: "Open", run: () => Panels.settings("updates") }
    })

    function facts() {
        const top = Disk.programs.slice(0, 4).map(one => `${one.name} ${Math.round(one.cpu)}% processor ${one.memory.toFixed(1)} GB`).join(", ")
        return `Time ${Clock.date} ${Clock.time}. Processor ${Processor.usage}%, ${Processor.temp} °C. Memory ${Memory.usedGb.toFixed(1)} of ${Memory.totalGb.toFixed(1)} GB.`
            + (Gpu.supported ? ` Graphics ${Gpu.usage}%, ${Gpu.temp} °C.` : "") + ` Disk ${Math.round(Disk.freeGb)} GB free.`
            + (Battery.available ? ` Battery ${Battery.level}%, ${Battery.status}.` : "") + (top ? ` Busiest programs: ${top}.` : "")
    }

    function look() { if (Settings.assistant && !finder.running) finder.running = true }

    // Whether the program and the model are there
    Process {
        id: finder
        command: ["sh", "-c", "command -v ollama > /dev/null && echo installed; curl -s -m 2 \"$1/api/tags\"", "sh", root.address]
        stdout: StdioCollector {
            onStreamFinished: {
                root.installed = text.startsWith("installed")
                try {
                    const models = JSON.parse(text.slice(text.indexOf("{"))).models.map(one => one.name)
                    root.ready = models.includes(root.model) || models.includes(root.model + ":latest")
                } catch (error) { root.ready = false }
            }
        }
    }

    // Only ever started by pressing the row. The script asks for the password itself if Ollama has to be installed
    function get() {
        if (getter.running) return
        progress = 0
        getter.running = true
    }

    Process {
        id: getter
        command: [decodeURIComponent(Qt.resolvedUrl("launcher/get-assistant.sh").toString().replace(/^file:\/\//, "")), root.model]
        stdout: SplitParser { onRead: line => { const part = parseFloat(line); if (!isNaN(part)) root.progress = part } }
        onExited: code => {
            root.progress = -1
            if (code == 0) { root.ready = true; Notifications.send({ app: "Assistant", glyph: "sparkle", title: "Assistant", body: "It is ready. Ask in the launcher." }) }
            else Notifications.send({ app: "Assistant", glyph: "sparkle", title: "Assistant", body: "Couldn't get it.", button: { text: "Try again", busy: "Trying again", run: () => root.get() } })
        }
    }

    function ask(text) {
        stop()
        question = text
        answer = ""
        problem = ""
        suggestion = null
        thinking = true
        const system = "You are the assistant of a Linux desktop called szatomi shell. Answer in the language of the question, in plain text without markdown, "
            + "in at most four short sentences. Use the facts only if the question is about this computer. If one of these actions would clearly help, "
            + "end with a line that is exactly 'ACTION: ' and its name: " + Object.keys(actions).join(", ") + ". Facts: " + facts()
        const messages = [{ role: "system", content: system }].concat(talk, [{ role: "user", content: text }])
        chat.command = ["curl", "-sN", "-m", "180", root.address + "/api/chat", "-d", JSON.stringify({ model: root.model, messages: messages, stream: true })]
        chat.running = true
    }

    function stop() { if (chat.running) { chat.stopped = true; chat.running = false } thinking = false }
    function forget() { stop(); question = ""; answer = ""; problem = ""; suggestion = null; talk = [] }

    Process {
        id: chat
        property bool stopped: false
        property string all: ""
        onStarted: { all = ""; stopped = false }
        stdout: SplitParser {
            onRead: line => {
                try {
                    const part = JSON.parse(line)
                    if (part.error) { root.problem = "It couldn't answer."; return }
                    chat.all += part.message?.content ?? ""
                } catch (error) { return }
                const action = chat.all.match(/\n?\s*ACTION:\s*(.*)$/)
                root.answer = (action ? chat.all.slice(0, action.index) : chat.all).trim()
            }
        }
        onExited: {
            if (stopped) return
            root.thinking = false
            const action = all.match(/ACTION:\s*(.+?)\s*$/)
            root.suggestion = action ? root.actions[action[1].toLowerCase().replace(/[.'"]/g, "")] ?? null : null
            if (root.answer == "" && root.problem == "") root.problem = "The assistant isn't running."
            else root.talk = root.talk.concat([{ role: "user", content: root.question }, { role: "assistant", content: root.answer }]).slice(-8)
        }
    }
}
