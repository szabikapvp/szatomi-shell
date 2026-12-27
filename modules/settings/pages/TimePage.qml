import QtQuick
import Quickshell.Io

import qs.components
import qs.config
import qs.services

Page {
    id: root
    property var zones: []
    property string zone: ""

    Groups { page: "datetime" }
    Group {
        title: "Where you are"
        SetRow {
            label: "Time zone"
            detail: "Your password is asked for."
            Dropdown { width: Settings.wide(200); options: root.zones; current: root.zone; onPicked: value => { if (!Power.test) set.exec(["timedatectl", "set-timezone", value]) } }
        }
    }
    Process {
        running: true
        command: ["sh", "-c", "timedatectl show -p Timezone --value; timedatectl list-timezones"]
        stdout: StdioCollector { onStreamFinished: { const lines = text.trim().split("\n"); root.zone = lines.shift(); root.zones = lines.map(name => ({ value: name, text: name.replace(/_/g, " ") })) } }
    }
    Process { id: set; onExited: check.running = true }
    Process { id: check; command: ["timedatectl", "show", "-p", "Timezone", "--value"]; stdout: StdioCollector { onStreamFinished: root.zone = text.trim() } }
}
