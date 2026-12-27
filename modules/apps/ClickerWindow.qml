import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

import qs.components
import qs.config
import qs.services

// The autoclicker: what it clicks and where, how fast, and what stops it
AppWindow {
    id: root

    readonly property bool aims: !AutoClicker.screenTarget || !AutoClicker.followCursor
    readonly property var point: AutoClicker.screenTarget ? AutoClicker.screenPoint : AutoClicker.windowPoint
    // What is clicked, in its own pixels
    readonly property size real: AutoClicker.screenTarget ? Qt.size(AutoClicker.pointScreen?.width ?? 1920, AutoClicker.pointScreen?.height ?? 1080)
        : AutoClicker.targetSize ? Qt.size(AutoClicker.targetSize[0], AutoClicker.targetSize[1]) : Qt.size(1280, 720)
    readonly property var keys: Shortcuts.keys(Settings.value("shortcutAutoClickerToggle"))

    title: "Autoclicker"
    room: Qt.size(Settings.wide(560), column.height + Settings.space3 * 2)
    minimumSize: Qt.size(Settings.wide(420), Settings.px(240))
    Component.onCompleted: { AutoClicker.prepare(); AutoClicker.refreshSize() }

    Scroller {
        anchors.fill: parent
        tone: Colors.ground
        contentHeight: column.height + Settings.space3 * 2

        Column {
            id: column
            x: Settings.space3
            y: Settings.space3
            width: parent.width - x * 2
            spacing: Settings.space3

            // WHERE

            Rectangle {
                id: where
                width: parent.width
                height: choices.height + picture.height + Settings.space3 * 3
                radius: Settings.radiusBox
                color: Colors.surface

                Flow {
                    id: choices
                    x: Settings.space3
                    y: Settings.space3
                    width: parent.width - x * 2
                    spacing: Settings.space2
                    Dropdown {
                        width: Settings.wide(210)
                        options: [{ value: "", text: "The screen" }]
                            .concat(AutoClicker.targetMissing ? [{ value: "missing", text: AutoClicker.targetName + ", not open" }] : [])
                            .concat(AutoClicker.windows.map(one => ({ value: one.address, text: `${AutoClicker.appName(AutoClicker.appId(one))}, ${one.title}` })))
                        current: AutoClicker.screenTarget ? "" : AutoClicker.targetWindow?.address ?? "missing"
                        onPicked: value => { if (value != "missing") AutoClicker.setTarget(AutoClicker.windows.find(one => one.address == value) ?? null) }
                    }
                    Options { visible: AutoClicker.screenTarget; options: [{ value: true, text: "At the pointer" }, { value: false, text: "One point" }]; current: AutoClicker.followCursor; onPicked: value => AutoClicker.setFollowCursor(value) }
                    Button { visible: AutoClicker.screenTarget && !AutoClicker.followCursor; glyph: "target"; tip: "Pick it on the screen"; onClicked: AutoClicker.pickOnScreen() }
                }

                ClippingRectangle {
                    id: picture
                    x: Settings.space3
                    y: choices.y + choices.height + Settings.space3
                    width: parent.width - x * 2
                    height: Math.round(Math.min(width * 9 / 16, Settings.px(300)))
                    radius: Settings.inner(Settings.radiusBox, Settings.space3, Settings.radiusSm)
                    color: Colors.plain.control
                    activeFocusOnTab: root.aims
                    Keys.onPressed: event => {
                        const by = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[event.key]
                        if (!by || !root.aims) return
                        const far = event.modifiers & Qt.ShiftModifier ? 10 : 1
                        AutoClicker.setPoint(root.point.x + by[0] * far / root.real.width, root.point.y + by[1] * far / root.real.height)
                        event.accepted = true
                    }

                    Item {
                        id: frame
                        readonly property real aspect: root.real.width / Math.max(1, root.real.height)
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height * aspect)
                        height: width / aspect

                        ScreencopyView {
                            anchors.fill: parent
                            live: root.visible
                            captureSource: AutoClicker.screenTarget ? AutoClicker.pointScreen : AutoClicker.targetWindow?.wayland ?? null
                            // The lines have to be the clearest thing on it
                            opacity: 0.45
                        }

                        Item {
                            visible: root.aims && !AutoClicker.targetMissing
                            anchors.fill: parent
                            readonly property real atX: Math.round((aim.pressed ? aim.x1 : root.point.x) * width)
                            readonly property real atY: Math.round((aim.pressed ? aim.y1 : root.point.y) * height)
                            id: lines

                            component Value: Rectangle {
                                property alias text: value.text
                                width: value.width + Settings.px(6) * 2
                                height: value.height + Settings.px(2) * 2
                                color: Colors.surface
                                StyledText { id: value; anchors.centerIn: parent; kind: "label" }
                            }
                            Rectangle { x: lines.atX; width: Settings.hairline; height: parent.height; color: Colors.text }
                            Rectangle { y: lines.atY; width: parent.width; height: Settings.hairline; color: Colors.text }
                            Rectangle { x: lines.atX - width / 2; y: lines.atY - height / 2; width: Settings.dot(10); height: width; color: Colors.text }
                            // From the left on the lying line, from the top on the standing one, where there is room
                            Value { x: lines.atX > width * 1.5 ? (lines.atX - width) / 2 : lines.atX + (frame.width - lines.atX - width) / 2; y: lines.atY > height + Settings.space2 ? lines.atY - height - Settings.space1 : lines.atY + Settings.space1; text: Math.round((aim.pressed ? aim.x1 : root.point.x) * root.real.width) }
                            Value { x: lines.atX + width + Settings.space2 < frame.width ? lines.atX + Settings.space1 : lines.atX - width - Settings.space1; y: lines.atY > height * 2.5 ? (lines.atY - height) / 2 : lines.atY + (frame.height - lines.atY - height) / 2; text: Math.round((aim.pressed ? aim.y1 : root.point.y) * root.real.height) }
                        }

                        MouseArea {
                            id: aim
                            property real x1: 0
                            property real y1: 0
                            anchors.fill: parent
                            enabled: root.aims
                            preventStealing: true
                            cursorShape: root.aims ? Qt.CrossCursor : Qt.ArrowCursor
                            function follow(mouse) { x1 = Math.max(0, Math.min(1, mouse.x / width)); y1 = Math.max(0, Math.min(1, mouse.y / height)) }
                            onPressed: mouse => { follow(mouse); picture.forceActiveFocus(Qt.MouseFocusReason) }
                            onPositionChanged: mouse => follow(mouse)
                            onReleased: AutoClicker.setPoint(x1, y1)
                        }
                    }

                    Rectangle {
                        visible: say.text != ""
                        anchors.centerIn: parent
                        width: say.width + Settings.space3 * 2
                        height: say.height + Settings.space2 * 2
                        radius: Settings.radiusMd
                        color: Colors.surface
                        StyledText { id: say; anchors.centerIn: parent; kind: "action"; text: AutoClicker.targetMissing ? `Open ${AutoClicker.targetName} to aim in it.` : root.aims ? "" : "Wherever the pointer is" }
                    }
                    FocusRing { shown: picture.activeFocus && aim.containsMouse == false; targetRadius: picture.radius }
                }
            }

            // HOW FAST

            Rectangle {
                width: parent.width
                height: speed.height + Settings.space4 * 2
                radius: Settings.radiusBox
                color: Colors.surface

                Row {
                    id: speed
                    x: Settings.space4
                    y: Settings.space4
                    spacing: Settings.space4
                    MainButton { id: go; glyph: AutoClicker.running ? "stop" : "play"; tip: AutoClicker.running ? "Stop" : "Start"; enabled: AutoClicker.canStart || AutoClicker.running; onClicked: AutoClicker.toggle() }
                    // Up to 50 with the hand, up to 1000 as a number
                    Ruler { anchors.verticalCenter: parent.verticalCenter; width: where.width - go.width - number.width - words.width - Settings.space4 * 4 - Settings.space2; from: 1; to: 50; value: AutoClicker.cps; normal: 10; onMoved: value => AutoClicker.setCps(value) }
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Settings.space2
                        NumberField { id: number; width: Settings.wide(68); from: Settings.autoClickerMinCps; to: Settings.autoClickerMaxCps; decimals: AutoClicker.cps < 10 && AutoClicker.cps % 1 != 0 ? 1 : 0; value: AutoClicker.cps; onMoved: value => AutoClicker.setCps(value) }
                        StyledText { id: words; anchors.verticalCenter: parent.verticalCenter; text: "per second" }
                    }
                }
            }
            Item {
                x: Settings.space3
                width: parent.width - x * 2
                height: buttons.height
                Row {
                    id: buttons
                    spacing: Settings.space2
                    StyledText { anchors.verticalCenter: parent.verticalCenter; quiet: true; tone: Colors.ground; text: "Button" }
                    Options { tone: Colors.ground; options: [{ value: "left", text: "Left" }, { value: "middle", text: "Middle" }, { value: "right", text: "Right" }]; current: AutoClicker.button; onPicked: value => AutoClicker.setButton(value) }
                }
                // Why it stopped by itself, or can't start
                StyledText {
                    x: buttons.width + Settings.space3
                    width: parent.width - x
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignRight
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    tone: Colors.ground
                    color: AutoClicker.pluginState == "error" ? Colors.ground.errorText : Colors.ground.muted
                    text: AutoClicker.running ? "" : AutoClicker.pluginState == "error" ? AutoClicker.pluginError + "." : AutoClicker.pluginState == "building" ? "Getting ready." : AutoClicker.notice
                }
            }

            // WHAT IT DOES AND WHAT STOPS IT

            Flow {
                x: Settings.space3
                width: parent.width - x * 2
                spacing: Settings.space2
                component Word: StyledText { height: Settings.tag; verticalAlignment: Text.AlignVCenter; tone: Colors.ground; quiet: true }
                Item { visible: AutoClicker.running; width: Settings.dot(8); height: Settings.tag; Mark { anchors.centerIn: parent; kind: "red"; live: true } }
                Word { visible: AutoClicker.running; quiet: false; text: "Running" }
                Word { text: "Stop with" }
                KeyCaps { tone: Colors.ground; keys: root.keys }
                Word { text: "or by moving the mouse quickly" }
            }
        }
    }
}
