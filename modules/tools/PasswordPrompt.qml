import QtQuick

import qs.components
import qs.config
import qs.services

Prompt {
    id: root

    readonly property var flow: Passwords.flow
    property bool more: false
    readonly property bool wrong: flow?.failed ?? false

    title: Passwords.said(flow?.message ?? "")
    detail: "Enter your password to allow it."
    onCancelled: flow?.cancelAuthenticationRequest()
    onWrongChanged: if (wrong) field.input.forceActiveFocus()

    function send() {
        if (!flow?.isResponseRequired) return
        flow.submit(field.text)
        field.text = ""
    }

    PasswordField {
        id: field
        focus: true
        width: parent.width
        enabled: root.flow?.isResponseRequired ?? false
        onEnabledChanged: if (enabled) input.forceActiveFocus()
        Component.onCompleted: input.forceActiveFocus()
        problem: text != "" ? "" : root.wrong ? "That's not it. Try again." : root.flow?.supplementaryIsError ? root.flow.supplementaryMessage : ""
        onAccepted: root.send()
        Accessible.name: "Password"
    }
    StyledText { visible: Keyboard.caps; quiet: true; text: "Caps lock is on." }
    Column {
        visible: root.more
        width: parent.width
        StyledText { width: parent.width; wrapMode: Text.WrapAnywhere; kind: "mono"; quiet: true; text: root.flow?.message ?? "" }
        StyledText { width: parent.width; wrapMode: Text.WrapAnywhere; kind: "mono"; quiet: true; text: root.flow?.actionId ?? "" }
    }
    Item {
        width: parent.width
        height: allow.height
        Button { x: -Settings.padding; kind: "quiet"; text: root.more ? "Less" : "Details"; onClicked: root.more = !root.more }
        Row {
            anchors.right: parent.right
            spacing: Settings.space2
            Button { text: "Cancel"; onClicked: root.cancelled() }
            Button { id: allow; kind: "main"; text: "Allow"; enabled: field.text != ""; onClicked: root.send() }
        }
    }
}
