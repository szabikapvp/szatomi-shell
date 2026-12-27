import QtQuick
import Quickshell.Services.Pam

// Asks the computer whether the password is right, the same way its own login does, so locked accounts and fingerprints
// work as they do there. `login` exists on every system
QtObject {
    id: root

    property var typed
    signal opened()

    property string answer: ""
    property string said: ""
    readonly property Connections asks: Connections {
        target: root.typed
        function onSend(text) {
            root.answer = text
            root.typed.busy = true
            root.typed.note = ""
            // Asked a second time, for a code or so
            if (root.pam.active && root.pam.responseRequired) root.reply()
            else if (!root.pam.active && !root.pam.start()) root.wrong("The password can't be checked right now.")
        }
        function onCleared() { if (root.pam.active) root.pam.abort(); root.typed.ask = "Password"; root.typed.busy = false; root.typed.note = "" }
    }

    function reply() { const text = answer; answer = ""; pam.respond(text) }
    function wrong(text) { answer = ""; typed.busy = false; typed.text = ""; typed.ask = "Password"; typed.problem = text }

    readonly property PamContext pam: PamContext {
        config: "login"
        onPamMessage: {
            if (responseRequired) {
                if (root.answer != "") { root.reply(); return }
                root.typed.ask = message.replace(/:\s*$/, "")
                root.typed.text = ""
                root.typed.busy = false
            } else if (messageIsError) root.said = message
            // It can say several things, like that the account is locked and for how long
            else root.typed.note = [root.typed.note, message].filter(text => text != "").join(" ")
        }
        onCompleted: result => {
            const said = root.said
            root.said = ""
            if (result == PamResult.Success) { root.answer = ""; root.opened() }
            else root.wrong(result == PamResult.Error ? "The password can't be checked right now." : said || root.typed.note || (result == PamResult.MaxTries ? "Too many tries. Wait a moment." : "That's not it. Try again."))
        }
    }
}
