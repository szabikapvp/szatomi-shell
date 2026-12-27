import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../components"
import "../../components/widgets"

import qs.old.config
import qs.services
import qs.old.utils

// Clicks an app, even on another workspace, or the screen. What to click is picked on the left, where, with which
// button and how fast on the right
ColumnLayout {
    id: root

    signal back()

    readonly property int preferredWidth: Settings.autoClickerPageWidth
    spacing: Settings.spacing * 2

    // Setting up takes a few seconds after a Hyprland update, so it starts as soon as the page opens
    Component.onCompleted: {
        AutoClicker.prepare()
        AutoClicker.refreshSize()
    }

    readonly property bool aimsAtPointer: AutoClicker.screenTarget && AutoClicker.followCursor
    readonly property bool preparing: AutoClicker.pluginState == "building"
    readonly property bool failed: AutoClicker.pluginState == "error"
    // Width and height of what the point is measured in, null until known
    readonly property var pointSpace: {
        const size = AutoClicker.screenTarget ? [AutoClicker.pointScreen?.width, AutoClicker.pointScreen?.height] : AutoClicker.targetSize
        return size?.[0] > 0 && size?.[1] > 0 ? size : null
    }

    PageHeader {
        title: "Autoclicker"
        onBack: root.back()
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Settings.spacing * 2

        // WHAT

        Rectangle {
            Layout.preferredWidth: (root.width - Settings.spacing * 2) * 0.4
            Layout.fillWidth: false
            Layout.fillHeight: true

            radius: Settings.radiusMd
            color: Colors.backgroundSubtle

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Settings.spacing * 1.5
                spacing: Settings.spacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Settings.px(2)

                    StyledText {
                        text: "Click in"
                        color: Colors.text
                        font.pixelSize: Settings.fontSize
                        font.family: Settings.fontFamily
                        font.bold: true
                        Layout.fillWidth: true
                    }

                    StyledText {
                        text: "Apps keep getting clicks on other workspaces"
                        color: Qt.alpha(Colors.text, 0.6)
                        font.pixelSize: Settings.fontSize - Settings.px(2)
                        font.family: Settings.fontFamily
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                    }
                }

                StyledScrollView {
                    id: targetView

                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    // Room for the focus ring, which the scroll area would cut off
                    readonly property int inset: Settings.focusRingWidth * 2
                    contentHeight: targetList.implicitHeight + inset * 2

                    ColumnLayout {
                        id: targetList

                        x: targetView.inset
                        y: targetView.inset
                        width: targetView.availableWidth - targetView.inset * 2
                        spacing: Settings.spacing / 2

                        ClickTargetItem {
                            icon: "computer"
                            text: "Screen"
                            subtext: "The pointer, or a point you pick"
                            selected: AutoClicker.screenTarget

                            onClicked: AutoClicker.setTarget(null)
                        }

                        // The app picked last while it's closed, so the choice still shows
                        ClickTargetItem {
                            visible: AutoClicker.targetMissing
                            image: AutoClicker.appIcon(AutoClicker.target)
                            text: AutoClicker.targetName
                            subtext: "Not open right now"
                            selected: true
                            missing: true
                        }

                        Repeater {
                            // Matched by window, so a row stays put while titles change and windows come and go
                            model: ScriptModel { values: AutoClicker.windows }

                            ClickTargetItem {
                                required property var modelData
                                readonly property string appId: AutoClicker.appId(modelData)

                                image: AutoClicker.appIcon(appId)
                                text: AutoClicker.appName(appId)
                                subtext: [modelData.title, modelData.workspace ? "Workspace " + modelData.workspace.name : ""].filter(part => part).join(" · ")
                                selected: AutoClicker.targetWindow === modelData

                                onClicked: AutoClicker.setTarget(modelData)
                            }
                        }
                    }
                }
            }
        }

        // HOW

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: Settings.spacing

            Section {
                title: "Where"
                description: AutoClicker.targetMissing ? "Open " + AutoClicker.targetName + " to aim in it"
                    : !AutoClicker.screenTarget ? "Click or drag on the picture to aim"
                    : root.aimsAtPointer ? "Clicks land wherever the pointer is"
                    : "Clicks land here without moving the pointer"

                Choices {
                    visible: AutoClicker.screenTarget
                    options: [{ text: "Follow pointer", value: true }, { text: "Fixed point", value: false }]
                    current: AutoClicker.followCursor
                    Layout.bottomMargin: Settings.spacing / 2

                    onPicked: (value) => AutoClicker.setFollowCursor(value)
                }

                // The display the point is on, once there are several
                Dropdown {
                    visible: AutoClicker.screenTarget && !AutoClicker.followCursor && Displays.arrangedCount > 1
                    size: "sm"
                    options: Displays.arranged.map(config => ({ text: config.label, value: config.name }))
                    current: AutoClicker.pointScreen?.name ?? ""
                    Layout.bottomMargin: Settings.spacing / 2

                    onPicked: (value) => AutoClicker.setPoint(AutoClicker.screenPoint.x, AutoClicker.screenPoint.y, Quickshell.screens.find(screen => screen.name == value))
                }

                ClickPreview {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Settings.autoClickerPreviewHeight

                    // Displays show their wallpaper, a live picture would show this panel inside itself
                    source: AutoClicker.targetWindow?.wayland ?? null
                    image: AutoClicker.screenTarget ? Wallpaper.forScreen(AutoClicker.pointScreen?.name ?? "") : ""
                    aspect: root.pointSpace ? root.pointSpace[0] / root.pointSpace[1] : 16 / 9
                    pointX: AutoClicker.screenTarget ? AutoClicker.screenPoint.x : AutoClicker.windowPoint.x
                    pointY: AutoClicker.screenTarget ? AutoClicker.screenPoint.y : AutoClicker.windowPoint.y
                    aiming: !root.aimsAtPointer && !AutoClicker.targetMissing
                    message: AutoClicker.targetMissing ? AutoClicker.targetName + " isn't open" : root.aimsAtPointer ? "Follows the pointer" : ""
                    messageIcon: AutoClicker.targetMissing ? "" : "cursor"

                    onPicked: (x, y) => AutoClicker.setPoint(x, y)
                    // Hyprland doesn't announce resizes, a resized capture is the sign to ask again
                    onCaptureSizeChanged: AutoClicker.refreshSize()
                }

                // Exact numbers, and on a display, the way to pick the point right on it
                RowLayout {
                    visible: !root.aimsAtPointer && !AutoClicker.targetMissing
                    Layout.fillWidth: true
                    Layout.topMargin: Settings.spacing / 2
                    spacing: Settings.spacing

                    StyledText {
                        // Pixels from the top left of the window or display
                        text: {
                            const point = AutoClicker.screenTarget ? AutoClicker.screenPoint : AutoClicker.windowPoint
                            const size = root.pointSpace
                            return size ? Math.round(point.x * size[0]) + " " + Math.round(point.y * size[1]) : ""
                        }
                        color: Qt.alpha(Colors.text, 0.6)
                        font.pixelSize: Settings.fontSize - Settings.px(2)
                        font.family: Settings.fontFamily
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    Button {
                        size: "sm"
                        icon: AutoClicker.screenTarget ? "crosshair" : ""
                        text: AutoClicker.screenTarget ? "Pick on screen" : "Center"
                        type: "ghost"
                        color: Colors.foreground
                        textColor: Colors.text
                        Layout.fillWidth: false

                        onClicked: AutoClicker.screenTarget ? AutoClicker.pickOnScreen() : AutoClicker.setPoint(0.5, 0.5)
                    }
                }
            }

            Section {
                title: "Button"

                Choices {
                    options: [{ text: "Left", value: "left" }, { text: "Middle", value: "middle" }, { text: "Right", value: "right" }]
                    current: AutoClicker.button

                    onPicked: (value) => AutoClicker.setButton(value)
                }
            }

            Section {
                id: speed

                // Follows the slider while it's dragged
                readonly property real shownCps: slider.dragging ? fromSlider(slider.dragValue) : AutoClicker.cps

                title: "Speed"
                description: "One click every " + interval(shownCps)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Settings.spacing

                    // Moves in equal ratios, so 0.1 to 1 gets as much room as 100 to 1000
                    ValueSlider {
                        id: slider

                        from: 0
                        to: 100
                        stepSize: 1
                        value: speed.toSlider(AutoClicker.cps)

                        onMoved: (value) => AutoClicker.setCps(speed.fromSlider(value))
                    }

                    // Typing only saves once it's a speed in range, anything else goes back
                    InputField {
                        id: field

                        readonly property real typed: Number(text.trim().replace(",", "."))
                        readonly property bool valid: text.trim() != "" && typed >= Settings.autoClickerMinCps && typed <= Settings.autoClickerMaxCps

                        size: "sm"
                        text: speed.format(speed.shownCps)
                        textColor: valid ? Colors.text : Colors.primary
                        Layout.fillWidth: false
                        Layout.preferredWidth: Settings.buttonHeight.sm * 2.5

                        onAccepted: commit()
                        onActiveFocusChanged: if (!activeFocus) commit()

                        function commit() {
                            if (valid && typed != AutoClicker.cps) AutoClicker.setCps(typed)
                            text = Qt.binding(() => speed.format(speed.shownCps))
                        }
                    }

                    StyledText {
                        text: "per second"
                        color: Qt.alpha(Colors.text, 0.6)
                        font.pixelSize: Settings.fontSize - Settings.px(2)
                        font.family: Settings.fontFamily
                    }
                }

                readonly property real logRange: Math.log(Settings.autoClickerMaxCps / Settings.autoClickerMinCps)

                function toSlider(cps) {
                    return Math.log(cps / Settings.autoClickerMinCps) / logRange * slider.to
                }

                // Two digits are plenty for a slider, and each step still lands on a new speed. Typing gives exact ones
                function fromSlider(position) {
                    return Number((Settings.autoClickerMinCps * Math.exp(position / slider.to * logRange)).toPrecision(2))
                }

                function format(cps) {
                    return cps < 10 ? String(Math.round(cps * 100) / 100) : String(Math.round(cps))
                }

                function interval(cps) {
                    const ms = 1000 / cps
                    if (ms >= 1000) return Math.round(ms / 100) / 10 + " s"
                    return (ms < 10 ? Math.round(ms * 10) / 10 : Math.round(ms)) + " ms"
                }
            }
        }
    }

    // STATUS

    RowLayout {
        Layout.fillWidth: true
        spacing: Settings.spacing * 1.5

        Loading { visible: root.preparing || AutoClicker.startPending }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Settings.px(2)

            StyledText {
                text: root.failed ? "Can't click right now"
                    : AutoClicker.running ? "Clicking " + AutoClicker.targetName
                    : root.preparing ? "Getting ready"
                    : AutoClicker.targetMissing ? AutoClicker.targetName + " isn't open"
                    : "Ready"
                color: root.failed ? Colors.primary : Colors.text
                font.pixelSize: Settings.fontSize
                font.family: Settings.fontFamily
                font.bold: true
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Settings.spacing / 2

                StyledText {
                    text: root.failed ? AutoClicker.pluginError
                        : AutoClicker.running ? Number(AutoClicker.clicks).toLocaleString(Qt.locale(), "f", 0) + (AutoClicker.clicks == 1 ? " click" : " clicks")
                        : root.preparing ? "Setting up clicking for this version of Hyprland"
                        : AutoClicker.targetMissing ? "Open it, or pick something else to click"
                        : AutoClicker.notice != "" ? AutoClicker.notice
                        : AutoClicker.needsLoad ? "The first start this session sets up clicking, the screen may blink once"
                        : "Start here, or from anywhere with"
                    color: Qt.alpha(Colors.text, 0.6)
                    font.pixelSize: Settings.fontSize - Settings.px(2)
                    font.family: Settings.fontFamily
                    wrapMode: Text.Wrap
                    Layout.fillWidth: !shortcutCaps.visible
                }

                KeyCaps {
                    id: shortcutCaps

                    visible: !root.failed && !AutoClicker.running && !root.preparing && !AutoClicker.targetMissing && AutoClicker.notice == "" && !AutoClicker.needsLoad
                    combo: Settings.shortcutAutoClickerToggle
                }

                Item { Layout.fillWidth: shortcutCaps.visible }
            }
        }

        Button {
            readonly property bool stopping: AutoClicker.running || AutoClicker.startPending

            size: "lg"
            icon: root.failed ? "reload" : stopping ? "stop" : "play"
            text: root.failed ? "Try again" : stopping ? "Stop" : "Start"
            color: stopping || root.failed ? Colors.foreground : Colors.primary
            textColor: stopping || root.failed ? Colors.background : Colors.text
            disabled: !root.failed && !stopping && (!AutoClicker.canStart || root.preparing)
            Layout.fillWidth: false

            onClicked: {
                if (root.failed) AutoClicker.prepare()
                else if (stopping) AutoClicker.stop()
                else AutoClicker.start()
            }
        }
    }
}
