import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import Quickshell.Wayland

import qs.components
import qs.config
import qs.services

// The lock screen before anyone is logged in. greetd checks the password and starts the chosen session
Scope {
    id: root

    // { name, shown } and { id, name, run, desktop }
    property var people: []
    property var sessions: []
    property string person: ""
    property string session: ""
    property var wallpapers: ({})
    property string answer: ""
    readonly property var chosen: sessions.find(one => one.id == session) ?? sessions[0]

    Process {
        running: true
        command: [Quickshell.shellPath("login/find.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = text.split("\n").filter(line => line != "").map(line => line.split("\t"))
                root.people = rows.filter(row => row[0] == "person").map(row => ({ name: row[1], shown: row[2] || row[1] }))
                root.sessions = rows.filter(row => row[0] == "session").map(row => ({ id: row[1], name: row[2], run: row[3], desktop: row[4] ?? "" }))
                // The ones of the last time
                root.person = (root.people.find(one => one.name == last.person) ?? root.people[0])?.name ?? ""
                root.session = (root.sessions.find(one => one.id == last.session) ?? root.sessions[0])?.id ?? ""
            }
        }
    }
    FileView {
        id: lastFile
        path: Quickshell.statePath("last-login.json")
        blockLoading: true
        blockWrites: true
        printErrors: false
        adapter: JsonAdapter { id: last; property string person: ""; property string session: "" }
    }
    FileView {
        path: Quickshell.statePath("screens.json")
        blockLoading: true
        printErrors: false
        Component.onCompleted: { try { root.wallpapers = JSON.parse(text()) } catch (error) {} }
    }

    Typed {
        id: words
        onSend: text => {
            root.answer = text
            busy = true
            note = ""
            if (Greetd.state == GreetdState.Authenticating) root.reply()
            else Greetd.createSession(root.person)
        }
        // A check that has begun can't be called back, and its answer would be taken for the next password's
        onCleared: { if (busy) return; if (Greetd.state != GreetdState.Inactive) Greetd.cancelSession(); ask = "Password"; note = ""; busy = false }
    }
    function reply() { const text = answer; answer = ""; Greetd.respond(text) }
    function wrong(text) { answer = ""; words.busy = false; words.text = ""; words.ask = "Password"; words.problem = text }
    function choose(name) { if (name != person && !words.busy) { person = name; words.clear() } }

    Connections {
        target: Greetd
        function onAuthMessage(message, isError, responseRequired, echoResponse) {
            if (!responseRequired) { words.note = message; Greetd.respond(""); return }
            if (root.answer != "") { root.reply(); return }
            words.ask = message.replace(/:\s*$/, "")
            words.text = ""
            words.busy = false
        }
        function onAuthFailure(message) { root.wrong("That's not it. Try again.") }
        // After a wrong password Quickshell still calls the session off. If greetd's helper has ended by then, that fails with
        // "Connection refused (os error 111)", which nobody waits for. Any other error leaves the session open, so it's called
        // off here, and what went wrong is in the journal
        function onError(message) {
            if (!words.busy) return
            root.wrong("The login didn't work. Try again.")
            Greetd.cancelSession()
        }
        function onReadyToLaunch() {
            last.person = root.person
            last.session = root.chosen?.id ?? ""
            lastFile.writeAdapter()
            // By its id: greetd puts the words of a command together again, so a longer one would fall apart
            Greetd.launch([Quickshell.shellPath("login/session.sh"), root.chosen?.id ?? "hyprland"], ["XDG_SESSION_TYPE=wayland", "XDG_CURRENT_DESKTOP=" + (root.chosen?.desktop || "Hyprland"), "XDG_SESSION_DESKTOP=" + (root.chosen?.desktop || "Hyprland"), "DESKTOP_SESSION=" + (root.chosen?.id ?? "hyprland")])
        }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: window
            required property var modelData
            screen: modelData
            color: Colors.bg
            exclusionMode: ExclusionMode.Ignore
            anchors { left: true; right: true; top: true; bottom: true }
            WlrLayershell.namespace: "quickshell"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: modelData == Quickshell.screens[0] ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            LockView {
                id: view
                anchors.fill: parent
                focus: true
                wallpaper: root.wallpapers[window.modelData.name] ?? Object.values(root.wallpapers)[0] ?? "ascii"
                typed: words
                caps: Keyboard.caps
                people: Repeater {
                    model: root.people.length > 1 ? root.people : []
                    Button {
                        required property var modelData
                        text: modelData.shown
                        kind: "quiet"
                        tone: view.tone
                        glyph: modelData.name == root.person ? "checkmark" : ""
                        focusPolicy: Qt.NoFocus
                        onClicked: root.choose(modelData.name)
                    }
                }
                corners: Row {
                    x: parent.width - width - view.margin
                    y: view.margin
                    spacing: Settings.space1
                    // A click goes to the next one, a list would need the keyboard
                    Button { visible: root.sessions.length > 1; focusPolicy: Qt.NoFocus; kind: "quiet"; tone: view.tone; text: root.chosen?.name ?? ""; tip: "Another session"; onClicked: root.session = root.sessions[(root.sessions.indexOf(root.chosen) + 1) % root.sessions.length].id }
                    Button { focusPolicy: Qt.NoFocus; kind: "quiet"; tone: view.tone; glyph: "weather-moon"; tip: "Sleep"; onClicked: Power.run("sleep") }
                    Button { focusPolicy: Qt.NoFocus; kind: "quiet"; tone: view.tone; glyph: "arrow-clockwise"; tip: "Restart"; onClicked: Power.run("restart") }
                    Button { focusPolicy: Qt.NoFocus; kind: "quiet"; tone: view.tone; glyph: "power"; tip: "Shut down"; onClicked: Power.run("off") }
                }
            }
        }
    }
}
