import QtQuick

import qs.components
import qs.config
import qs.services

Page {
    id: root

    Groups { page: "controlcenter" }
    Group {
        SetRow { label: "Boxes"; detail: "Hold one in the control center to move it, or start here."; Button { text: "Rearrange"; onClicked: { Panels.show("control", Displays.mainScreen?.name ?? ""); Qt.callLater(Panels.rearrange) } } }
    }

    // YOUR SERVERS

    Group {
        id: servers
        title: "Your servers"
        function save(list) { Settings.set("servers", list) }

        StyledText { width: parent.width; wrapMode: Text.Wrap; quiet: true; bottomPadding: Settings.space2; text: Servers.list.length == 0 ? "Computers you want to know about. The box in the control center says if one is down." : "Each one is asked once a minute. It's up when any of its addresses answers." }
        Repeater {
            model: Servers.list
            SetRow {
                id: server
                required property var modelData
                required property int index
                line: index > 0
                label: modelData.name
                detail: modelData.addresses.join(", ") + (modelData.port ? ", port " + modelData.port : "")
                Row {
                    spacing: Settings.space2
                    Tag { anchors.verticalCenter: parent.verticalCenter; visible: Servers.asked; text: Servers.up[server.modelData.name] ? "up" : "down"; mark: Servers.up[server.modelData.name] ? "solid" : "red" }
                    Button { glyph: "delete"; tip: "Remove"; onClicked: servers.save(Servers.list.filter((one, i) => i != server.index)) }
                }
            }
        }
        Column {
            width: parent.width
            topPadding: Settings.space2
            spacing: Settings.space2
            Flow {
                width: parent.width
                spacing: Settings.space2
                Field { id: name; width: Settings.wide(140); hint: "Name"; onAccepted: add.clicked() }
                Field { id: address; width: Settings.wide(240); hint: "Addresses, with spaces between"; onAccepted: add.clicked() }
                Field { id: port; width: Settings.wide(88); hint: "Port"; onAccepted: add.clicked() }
                Button {
                    id: add
                    text: "Add"
                    enabled: name.text.trim() != "" && address.text.trim() != "" && /^\d{0,5}$/.test(port.text) && !Servers.list.some(one => one.name == name.text.trim())
                    onClicked: {
                        if (!enabled) return
                        // Only what an address is made of, so nothing else can reach the program that asks
                        const addresses = address.text.split(/[\s,]+/).filter(one => /^[A-Za-z0-9][A-Za-z0-9.:_-]*$/.test(one))
                        if (addresses.length == 0) return
                        servers.save(Servers.list.concat([{ name: name.text.trim().replace(/[|\n]/g, ""), addresses: addresses, port: parseInt(port.text) || 0 }]))
                        name.text = address.text = port.text = ""
                    }
                }
            }
        }
    }
}
