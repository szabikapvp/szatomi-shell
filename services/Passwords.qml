pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Polkit

// Programs that need more rights ask through this. Only one agent can answer for a session, so a test never registers
Singleton {
    id: root

    readonly property var agent: maker.item
    // For tests, something that looks like a request
    property var pretend: null
    readonly property var flow: pretend ?? (agent?.isActive ? agent.flow : null)

    LazyLoader { id: maker; active: !Power.test; PolkitAgent { path: "/org/szatomi/shell/polkit" } }

    // "Authentication is required to install updates" says it from the wrong side. In other languages it stays as it is
    function said(message) {
        const what = message.match(/^Authentication is (?:required|needed) to ([^]*?)\.?$/)
        return what ? "A program wants to " + what[1] : message.replace(/\.$/, "")
    }
}
