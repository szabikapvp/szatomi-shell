import QtQuick
import Quickshell.Io
import Quickshell.Services.Pipewire

import qs.components
import qs.config
import qs.services

// What only few people need of a sound device: the balance of its channels, its profile and its port
Column {
    id: root

    property var node: null
    readonly property bool input: node ? !node.isSink : false
    readonly property string deviceId: node?.properties["device.id"] ?? ""
    readonly property int cardDevice: Number(node?.properties["card.profile.device"] ?? -1)
    // The device's own list of what it can be, empty for made-up devices
    property var params: ({})
    readonly property int profile: params.Profile?.[0]?.index ?? -1
    readonly property var profiles: (params.EnumProfile ?? []).filter(entry => entry.name != "off" && (entry.available != "no" || entry.index == profile))
    readonly property var routes: (params.EnumRoute ?? []).filter(entry => entry.direction == (input ? "Input" : "Output") && entry.devices.includes(cardDevice) && entry.profiles.includes(profile))
    readonly property int route: (params.Route ?? []).find(entry => entry.device == cardDevice)?.index ?? -1

    readonly property var channels: (node?.audio?.channels.length ?? 0) > 1 ? node.audio.channels : []
    // Many devices have none of it
    readonly property bool any: channels.length > 0 || profiles.length > 1 || routes.length > 1

    topPadding: Settings.space2
    bottomPadding: Settings.space2
    spacing: Settings.space2
    onDeviceIdChanged: read()
    function read() { if (deviceId != "") dump.running = true }

    Process {
        id: dump
        command: ["pw-dump", root.deviceId]
        stdout: StdioCollector { onStreamFinished: { try { root.params = JSON.parse(text)[0]?.info?.params ?? {} } catch (error) { root.params = {} } } }
    }
    // The change is only done a moment after it was asked for
    Timer { id: later; interval: 300; onTriggered: root.read() }

    Repeater {
        model: root.channels
        Row {
            id: channel
            required property int index
            required property var modelData
            width: root.width
            spacing: Settings.space3
            StyledText { id: name; anchors.verticalCenter: parent.verticalCenter; width: Settings.px(88); elide: Text.ElideRight; text: PwAudioChannel.toString(channel.modelData).replace(/([a-z])([A-Z])/g, "$1 $2").toLowerCase().replace(/^./, letter => letter.toUpperCase()) }
            Ruler { width: parent.width - name.width - Settings.space3; value: Math.round((root.node.audio.volumes[channel.index] ?? 0) * 100); onMoved: value => Audio.setVolume(root.node, value / 100, channel.index) }
        }
    }

    SetRow {
        visible: root.profiles.length > 1
        label: "Profile"
        Dropdown { width: Math.min(implicitWidth, root.width); options: root.profiles.map(entry => ({ value: entry.index, text: entry.description })); current: root.profile; onPicked: value => { Audio.setProfile(root.deviceId, value); later.restart() } }
    }
    SetRow {
        visible: root.routes.length > 1
        label: "Port"
        Dropdown { width: Math.min(implicitWidth, root.width); options: root.routes.map(entry => ({ value: entry.index, text: entry.description + (entry.available == "no" ? ", unplugged" : "") })); current: root.route; onPicked: value => { Audio.setRoute(root.deviceId, value, root.cardDevice); later.restart() } }
    }
}
