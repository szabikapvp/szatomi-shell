import QtQuick
import Quickshell.Services.Pipewire

import qs.components
import qs.config
import qs.services

Page {
    id: root
    Component.onCompleted: Audio.refreshClients()

    // A volume: the ruler, and the number at its right. Pressing the icon mutes
    component Volume: Row {
        id: volume
        property var node
        property string glyph
        width: parent.width
        spacing: Settings.space3
        Button { id: mute; glyph: volume.glyph; tip: volume.node?.audio?.muted ? "Unmute" : "Mute"; onClicked: volume.node.audio.muted = !volume.node.audio.muted }
        Ruler {
            width: parent.width - mute.width - number.width - Settings.space3 * 2
            anchors.verticalCenter: parent.verticalCenter
            value: Math.round((volume.node?.audio?.volume ?? 0) * 100)
            normal: 50
            onMoved: value => Audio.setVolume(volume.node, value / 100)
        }
        StyledText { id: number; width: Settings.px(44); anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; quiet: volume.node?.audio?.muted ?? false; text: volume.node?.audio?.muted ? "Muted" : Math.round((volume.node?.audio?.volume ?? 0) * 100) + "%" }
    }

    // The devices, the current one black. The one that is on opens up for what only few people need
    component Devices: Column {
        id: devices
        property var nodes: []
        width: parent.width
        Repeater {
            model: devices.nodes
            Column {
                id: device
                required property var modelData
                property bool open: false
                width: parent.width
                ListRow {
                    x: -Settings.space3
                    width: parent.width + Settings.space3 * 2
                    glyph: Audio.nodeIcon(device.modelData)
                    text: Audio.nodeName(device.modelData)
                    on: Audio.isDefault(device.modelData)
                    onClicked: on ? device.open = !device.open : Audio.setDefault(device.modelData)
                    onRightClicked: device.open = !device.open
                    Pressable {
                        id: more
                        visible: details.any
                        anchors.verticalCenter: parent.verticalCenter
                        width: Settings.controlSmall
                        height: width
                        tone: parent.parent.parent.on ? Colors.black : Colors.plain
                        tip: device.open ? "Less" : "More"
                        onClicked: device.open = !device.open
                        contentItem: Item { Icon { anchors.centerIn: parent; name: device.open ? "chevron-up" : "chevron-down"; color: more.tone.text } }
                    }
                }
                AudioDevice { id: details; visible: device.open && any; width: parent.width; node: device.modelData }
            }
        }
    }

    Group {
        title: "Goes to"
        spacing: Settings.space2
        Volume { visible: node != null; node: Pipewire.defaultAudioSink; glyph: Audio.icon }
        Devices { nodes: Audio.outputs }
        StyledText { visible: Audio.outputs.length == 0; quiet: true; text: "Nothing to play sound on." }
    }

    Group {
        title: "Comes from"
        spacing: Settings.space2
        Volume { visible: node != null; node: Pipewire.defaultAudioSource; glyph: Audio.micMuted ? "mic-off" : "mic" }
        // It hears you when these move
        DotRow {
            visible: Pipewire.defaultAudioSource != null
            count: Math.floor(parent.width / Settings.dot(10))
            value: Math.sqrt(hearing.peak)
            PwNodePeakMonitor { id: hearing; node: Pipewire.defaultAudioSource; enabled: root.visible }
        }
        Devices { nodes: Audio.inputs }
        StyledText { visible: Audio.inputs.length == 0; quiet: true; text: "No microphone." }
    }

    // Everything that plays, each with its own volume. Pressing the number mutes
    component Source: Row {
        id: played
        property string name
        property string glyph: "app-generic"
        property string image: ""
        property real volume
        property bool muted
        signal moved(real volume)
        signal toggled()
        width: parent.width
        spacing: Settings.space3
        Item {
            id: icon
            width: Settings.control
            height: width
            Image { id: picture; anchors.centerIn: parent; width: Settings.px(24); height: width; source: played.image; sourceSize: Qt.size(48, 48); visible: status == Image.Ready }
            Icon { anchors.centerIn: parent; visible: !picture.visible; name: played.glyph }
        }
        Column {
            width: parent.width - icon.width - number.width - Settings.space3 * 2
            StyledText { width: parent.width; elide: Text.ElideRight; text: played.name }
            Ruler { width: parent.width; value: Math.round(played.volume * 100); normal: 100; onMoved: value => played.moved(value / 100); Accessible.name: played.name }
        }
        Button {
            id: number
            width: Settings.px(56)
            kind: "quiet"
            anchors.verticalCenter: parent.verticalCenter
            text: played.muted ? "Muted" : Math.round(played.volume * 100) + "%"
            tip: played.muted ? "Unmute" : "Mute"
            onClicked: played.toggled()
        }
    }

    Group {
        title: "Mixer"
        spacing: Settings.space2
        Source { name: "Music player"; glyph: "music-note-2"; volume: Music.volume; muted: Music.muted; onMoved: volume => Music.setVolume(volume); onToggled: Music.setMuted(!muted) }
        Source { name: "System sounds"; glyph: "alert"; volume: Sounds.volume; muted: Sounds.muted; onMoved: volume => Sounds.setVolume(volume); onToggled: Sounds.setMuted(!muted) }
        Repeater {
            model: Audio.apps
            Source {
                required property var modelData
                name: Audio.appName(modelData)
                image: Audio.appIcon(modelData)
                volume: Audio.appVolume(modelData)
                muted: Audio.appMuted(modelData)
                onMoved: volume => Audio.setAppVolume(modelData, volume)
                onToggled: Audio.setAppMuted(modelData, !muted)
            }
        }
    }
}
