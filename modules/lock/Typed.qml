import QtQuick

// What is typed for a password, the same on every display. `send` goes to whoever checks it
QtObject {
    id: root

    property string text: ""
    // "Password", or what is asked instead
    property string ask: "Password"
    property string problem: ""
    property string note: ""
    property bool busy: false
    signal send(string text)
    signal cleared()

    onTextChanged: { if (text != "") { problem = ""; forget.restart() } else forget.stop() }

    function enter() { if (text != "" && !busy) send(text) }
    function clear() { text = ""; problem = ""; cleared() }

    // Half a password isn't left on the screen
    readonly property Timer forget: Timer { interval: 30000; onTriggered: if (!root.busy) root.clear() }
}
