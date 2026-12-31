import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

import qs.components
import qs.config
import qs.services
import qs.utils

// The bar. The control center button and the workspaces at the left, whatever comes and goes in the exact middle, what is
// live, the icons, the date and the time at the right
PanelWindow {
    id: bar

    required property var modelData
    readonly property string display: screen?.name ?? ""
    readonly property bool main: display == Displays.mainScreen?.name
    readonly property bool covered: Fullscreen.coversBar(screen)

    // Where a menu grows out of: its button, in the coordinates of the screen
    readonly property var buttons: ({ time: clock, battery: battery, volume: volume, network: network, music: music, tray: tray, control: control })

    function rectOf(name) {
        // By its middle, which stays where it is while the button is pressed and a little smaller
        const button = buttons[name], at = button.mapToItem(null, button.width / 2, button.height / 2)
        const top = Settings.barOnTop ? Settings.barGap : screen.height - height - Settings.barGap
        return Qt.rect(at.x - button.width / 2 + Settings.barGap, at.y - button.height / 2 + top, button.width, button.height)
    }

    screen: modelData
    color: "transparent"
    implicitHeight: Settings.bar
    // Hyprland adds the margin itself, and its own gap between this and the windows
    exclusiveZone: implicitHeight
    anchors { left: true; right: true; bottom: !Settings.barOnTop; top: Settings.barOnTop }
    margins {
        left: Settings.barGap; right: Settings.barGap
        top: Settings.barOnTop ? Settings.barGap : 0
        bottom: Settings.barOnTop ? 0 : Settings.barGap
    }
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.keyboardFocus: main && (Notifications.focused || Notifications.writing) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Rectangle {
        anchors.fill: parent
        color: Colors.bg
        radius: Settings.barFloating ? Settings.windowRadius : 0
    }

    // A click on the bar is one outside of what is open, unless it's on a button that opens something itself. It only
    // watches, so what is under it still gets the click
    Item {
        anchors.fill: parent
        z: 1
        PointHandler {
            acceptedButtons: Qt.AllButtons
            onActiveChanged: {
                if (!active || Panels.open == "") return
                const at = point.position
                if (!Object.values(bar.buttons).some(button => button.visible && button.contains(parent.mapToItem(button, at.x, at.y)))) Panels.outside()
            }
        }
    }

    FocusScope {
        id: keyboard
        anchors.fill: parent
        focus: true

        Connections {
            target: Notifications
            function onFocusedChanged() { if (Notifications.focused) keyboard.forceActiveFocus() }
        }

        // A notification reached with its shortcut
        Keys.onPressed: event => {
            if (!Notifications.focused || !Notifications.line) return
            if (event.key == Qt.Key_Return || event.key == Qt.Key_Enter) Notifications.press(Notifications.line)
            else if (event.key == Qt.Key_Up) { Notifications.focused = false; Panels.show("time", bar.display) }
            else if (event.key == Qt.Key_Delete) Notifications.dismiss(Notifications.line)
            else if (event.key == Qt.Key_Escape) Notifications.focused = false
            else return
            event.accepted = true
        }

        Row {
            id: left
            x: Settings.space1
            anchors.verticalCenter: parent.verticalCenter
            spacing: Settings.px(5)

            Pressable {
                id: control
                focusPolicy: Qt.NoFocus
                tip: Panels.isOpen("control", bar.display) ? "" : "Control center"
                tipKeys: Shortcuts.keys(Settings.value("shortcutControlCenter"))
                width: Settings.control
                height: Settings.control
                onClicked: Panels.toggle("control", bar.display)
                contentItem: Item {
                    Rectangle {
                        anchors.centerIn: parent
                        width: Settings.px(20)
                        height: width
                        radius: Settings.radiusBarButton
                        color: control.lit ? Colors.accentHover : Colors.accent
                        Behavior on color { ColorAnim {} }
                    }
                }
            }

            Workspaces { display: bar.display }
        }

        Item {
            id: middle
            anchors.centerIn: parent
            // The same room on both sides, so the middle is the middle of the screen
            width: parent.width - 2 * (Math.max(left.x + left.width, parent.width - right.x) + Settings.space4)
            height: parent.height
            readonly property bool popup: block.there || block.wanted

            Pressable {
                id: music
                anchors.centerIn: parent
                visible: Settings.barMusic && Playing.there && !line.visible && !middle.popup
                focusPolicy: Qt.NoFocus
                tip: Panels.isOpen("music", bar.display) ? "" : title.truncated ? Playing.title : Playing.artist
                // The squares are as far from the side as from the top and the bottom
                leftPadding: Math.round((height - dots.height) / 2)
                rightPadding: Settings.padding
                width: song.width + leftPadding + rightPadding
                height: Settings.control
                onClicked: Panels.toggle("music", bar.display)
                onMiddleClicked: Playing.toggle()
                background: Rectangle { radius: music.radius; color: music.lit ? Colors.control : "transparent" }
                contentItem: Item {
                    Row {
                        id: song
                        anchors.centerIn: parent
                        spacing: Settings.space2
                        MusicDots { id: dots; anchors.verticalCenter: parent.verticalCenter; visible: music.visible }
                        StyledText { id: title; anchors.verticalCenter: parent.verticalCenter; tone: Colors.ground; width: Math.min(implicitWidth, Settings.px(200)); elide: Text.ElideRight; text: Playing.title }
                    }
                }
            }

            NotificationLine {
                id: line
                anchors.centerIn: parent
                most: Math.min(parent.width, Settings.px(480))
                entry: bar.main ? Notifications.line : null
                opacity: middle.popup ? 0 : 1
                enabled: !middle.popup
                onOpened: { Panels.show("time", bar.display); Notifications.leave() }
            }

            PopupBlock {
                id: block
                anchors.centerIn: parent
                wanted: Popups.shown && Popups.display == bar.display && !bar.covered
            }
        }

        Row {
            id: right
            anchors.right: parent.right
            anchors.rightMargin: Settings.px(6)
            anchors.verticalCenter: parent.verticalCenter

            // Live: a red square for what others can see, an icon for the rest, and the time
            Repeater {
                model: Live.entries
                Pressable {
                    id: live
                    required property var modelData
                    focusPolicy: Qt.NoFocus
                    tip: modelData.name
                    leftPadding: Settings.space2
                    rightPadding: Settings.padding
                    width: words.width + leftPadding + rightPadding
                    height: Settings.control
                    onClicked: modelData.open()
                    onMiddleClicked: modelData.stop()
                    background: Rectangle { radius: live.radius; color: live.lit ? Colors.control : "transparent" }
                    contentItem: Item {
                        Row {
                            id: words
                            anchors.centerIn: parent
                            spacing: Settings.space2
                            Mark { visible: live.modelData.glyph == ""; anchors.verticalCenter: parent.verticalCenter; kind: "red"; live: true }
                            Icon { visible: live.modelData.glyph != ""; anchors.verticalCenter: parent.verticalCenter; tone: Colors.ground; name: live.modelData.glyph }
                            StyledText { anchors.verticalCenter: parent.verticalCenter; tone: Colors.ground; text: live.modelData.text() }
                        }
                    }
                }
            }

            Pressable {
                visible: Updates.count > 0
                focusPolicy: Qt.NoFocus
                tip: Updates.count == 1 ? "1 update" : Updates.count + " updates"
                width: Settings.control
                height: Settings.control
                onClicked: Shortcuts.triggered("updates")
                contentItem: Item { Mark { anchors.centerIn: parent; tone: Colors.ground } }
            }

            BarButton {
                id: tray
                visible: Settings.barTray && Tray.apps.length > 0
                glyph: "more-horizontal"
                open: Panels.isOpen("tray", bar.display)
                says: Tray.apps.length == 1 ? Tray.apps[0].name : Tray.apps.length + " apps in the background"
                onClicked: Panels.toggle("tray", bar.display)
                Mark { visible: Tray.wants && !tray.open; tone: Colors.ground; anchors { right: parent.right; top: parent.top; margins: Settings.px(3) } }
            }

            BarButton {
                id: network
                visible: Settings.barWifi && (Network.hasWifi || Network.ethernet)
                glyph: Network.icon
                open: Panels.isOpen("network", bar.display)
                says: Network.ethernet ? "Cable" : Network.wifiStatus == "connected" ? `${Network.networkName}, ${Network.networkStrength}%` : Network.wifiEnabled ? "Not connected" : "Wi-Fi off"
                onClicked: Panels.toggle("network", bar.display)
                onMiddleClicked: if (Network.hasWifi) Network.toggleWifi()
                choices: () => Network.wifiNetworks.slice().sort((a, b) => b.strength - a.strength).slice(0, 8).map(network => ({
                    icon: network.active ? "checkmark" : Network.strengthIcon(network.strength), text: network.ssid,
                    run: () => { if (!network.active) Network.connectToWifiNetwork(network); if (network.askingPassword) Panels.show("network", bar.display) }
                })).concat([{ icon: "settings", text: "Network settings", run: () => Shortcuts.triggered("network") }])
            }

            BarButton {
                visible: Settings.barLanguage && Keyboard.layouts.length > 1
                implicitWidth: Math.max(Settings.control, code.width + Settings.padding * 2)
                says: Keyboard.name
                onClicked: Keyboard.next()
                StyledText { id: code; anchors.centerIn: parent; kind: "label"; tone: Colors.ground; text: Keyboard.code }
            }

            BarButton {
                visible: Settings.barBluetooth && Bluetooth.available
                glyph: Bluetooth.icon
                says: Bluetooth.connectedDevice?.name ?? (Bluetooth.enabled ? "Bluetooth" : "Bluetooth off")
                choices: () => Bluetooth.devices.filter(device => device.paired).map(device => ({ icon: device.connected ? "checkmark" : Bluetooth.deviceIcon(device), text: device.name,
                    run: () => device.connected ? Bluetooth.disconnectDevice(device) : Bluetooth.connectDevice(device) }))
                    .concat([{ icon: "settings", text: "Bluetooth settings", run: () => Shortcuts.triggered("bluetooth") }])
                onClicked: Shortcuts.triggered("bluetooth")
                onMiddleClicked: Bluetooth.toggle()
            }

            BarButton {
                id: volume
                visible: Settings.barVolume
                glyph: Audio.icon
                open: Panels.isOpen("volume", bar.display)
                says: Popups.volumeText
                onClicked: Panels.toggle("volume", bar.display)
                onMiddleClicked: Audio.toggleMute()
                choices: () => Audio.outputs.map(node => ({ icon: Audio.isDefault(node) ? "checkmark" : Audio.nodeIcon(node), text: Audio.nodeName(node), run: () => Audio.setDefault(node) }))
                    .concat([{ icon: "settings", text: "Sound settings", run: () => Shortcuts.triggered("audio") }])
                Notches { onTurned: notches => Audio.adjust(notches * 5) }
            }

            BarButton {
                id: battery
                visible: Settings.barBattery && Battery.available
                open: Panels.isOpen("battery", bar.display)
                says: Battery.level + "%, " + Battery.status
                // As far from the sides as from the top and the bottom
                implicitWidth: squares.width + height - squares.height
                onClicked: Panels.toggle("battery", bar.display)
                DotRow { id: squares; anchors.centerIn: parent; count: 5; dot: 6; value: Battery.level / 100; color: Battery.critical ? Colors.error : battery.ink }
            }

            BarButton {
                id: clock
                open: Panels.isOpen("time", bar.display)
                leftPadding: Notifications.unseen ? Settings.space2 : Settings.padding
                rightPadding: Settings.padding
                implicitWidth: when.width + leftPadding + rightPadding
                onClicked: Panels.toggle("time", bar.display)
                Row {
                    id: when
                    x: clock.leftPadding
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Settings.space2
                    Mark { anchors.verticalCenter: parent.verticalCenter; visible: Notifications.unseen; tone: clock.open ? Colors.black : Colors.ground }
                    StyledText { visible: Settings.barDate; anchors.verticalCenter: parent.verticalCenter; text: Clock.dateShort; color: clock.open ? Colors.black.muted : Colors.ground.muted }
                    // Narrow figures, always in the room of zeros, the widest ones, so nothing beside it moves with the minutes
                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        width: room.implicitWidth
                        height: room.implicitHeight
                        StyledText { id: room; visible: false; kind: "time"; tabular: false; text: Clock.time.replace(/\d/g, "0") }
                        StyledText { anchors.right: parent.right; kind: "time"; tabular: false; text: Clock.time; color: clock.ink }
                    }
                }
            }
        }
    }
}
