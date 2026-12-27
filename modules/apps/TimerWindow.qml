import QtQuick

import qs.components
import qs.config
import qs.services
import "../../services/launcher/Calculator.js" as Calculator

// A timer, alarms and a stopwatch. The time is typed right into the dial
AppWindow {
    id: root

    property string page: Timers.counting && !Timers.running ? "stopwatch" : "timer"
    property string typed: ""
    readonly property var wanted: Calculator.length(typed)

    title: "Timer"
    room: Qt.size(Settings.wide(300), Settings.space3 * 2 + column.height + Settings.space4 * 2)
    minimumSize: Qt.size(Settings.wide(280), Settings.px(200))

    Binding { target: Timers; property: "fine"; value: root.page == "stopwatch" && root.visible }

    component Center: Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: Settings.space2 }

    Rectangle {
        x: Settings.space3
        y: Settings.space3
        width: parent.width - x * 2
        height: parent.height - y * 2
        radius: Settings.radiusBox
        color: Colors.surface

        FocusScope {
            id: keys
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                if (event.key == Qt.Key_Tab && event.modifiers & Qt.ControlModifier) { const all = ["timer", "alarm", "stopwatch"]; root.page = all[(all.indexOf(root.page) + 1) % 3] }
                else if (event.key == Qt.Key_Space && root.page == "stopwatch") Timers.toggleStopwatch()
                else if (event.key == Qt.Key_Space && root.page == "timer" && Timers.running) Timers.pause()
                else return
                event.accepted = true
            }

            Scroller {
                anchors.fill: parent
                contentHeight: column.height + Settings.space4 * 2

                Column {
                    id: column
                    y: Settings.space4
                    width: parent.width
                    spacing: Settings.space4

                    Tabs {
                        anchors.horizontalCenter: parent.horizontalCenter
                        tabs: [{ value: "timer", text: "Timer" }, { value: "alarm", text: "Alarm" }, { value: "stopwatch", text: "Stopwatch" }]
                        current: root.page
                        onPicked: value => root.page = value
                    }

                    // TIMER

                    Dial {
                        id: dial
                        visible: root.page != "alarm"
                        readonly property bool typing: root.page == "timer" && !Timers.running
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Settings.wide(224)
                        height: width
                        value: root.page == "stopwatch" ? Timers.passed % 60000 / 60000 : Timers.running && Timers.length > 0 ? 1 - Timers.left / Timers.length : 0
                        number: typing ? "" : root.page == "stopwatch" ? Timers.tenths(Timers.passed) : Timers.text(Timers.left)
                        word: root.page == "stopwatch" ? (Timers.rounds.length > 0 ? "Round " + (Timers.rounds.length + 1) : "") : Timers.label || "of " + Timers.lengthText(Timers.length / 60000)

                        Column {
                            visible: dial.typing
                            anchors.centerIn: parent
                            width: parent.width * 0.72
                            TextInput {
                                id: input
                                focus: dial.typing
                                width: parent.width
                                horizontalAlignment: TextInput.AlignHCenter
                                font: example.font
                                color: Colors.text
                                selectionColor: Colors.plain.selected
                                selectedTextColor: Colors.plain.textOnSelected
                                selectByMouse: true
                                clip: true
                                renderType: Text.NativeRendering
                                cursorVisible: activeFocus
                                Accessible.name: "How long"
                                onTextChanged: root.typed = text
                                onAccepted: root.begin()
                                StyledText { id: example; visible: input.text == ""; anchors.horizontalCenter: parent.horizontalCenter; kind: "num"; text: "10"; color: Colors.faint }
                            }
                            StyledText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.Wrap
                                quiet: true
                                text: root.typed.trim() == "" ? "minutes, or 1:30" : root.wanted ? Timers.lengthText(root.wanted.minutes) + (root.wanted.name ? ", " + root.wanted.name : "") : "Like 10, 1:30 or 45 s"
                            }
                        }
                    }

                    Center {
                        visible: root.page == "timer"
                        Repeater { model: Timers.recent; Button { required property var modelData; still: true; text: Timers.lengthText(modelData); onClicked: Timers.start(modelData) } }
                    }
                    Center {
                        visible: root.page == "timer"
                        Button { visible: Timers.running; text: Timers.paused > 0 ? "Go on" : "Pause"; tipKeys: ["Space"]; onClicked: Timers.pause() }
                        Button { kind: "main"; text: Timers.running || Timers.ringing ? "Stop" : "Start"; onClicked: { if (Timers.ringing) Timers.stopRinging(); else if (Timers.running) Timers.cancel(); else root.begin(); input.forceActiveFocus() } }
                    }

                    // STOPWATCH

                    Center {
                        visible: root.page == "stopwatch"
                        Button { visible: Timers.counting; text: Timers.started > 0 ? "Round" : "Clear"; onClicked: Timers.started > 0 ? Timers.nextRound() : Timers.clearStopwatch() }
                        Button { kind: "main"; text: Timers.started > 0 ? "Stop" : Timers.counting ? "Go on" : "Start"; tipKeys: ["Space"]; onClicked: Timers.toggleStopwatch() }
                    }
                    Column {
                        visible: root.page == "stopwatch" && Timers.rounds.length > 0
                        x: Settings.space1
                        width: parent.width - x * 2
                        Repeater {
                            model: root.page == "stopwatch" ? Timers.rounds : []
                            Item {
                                required property var modelData
                                required property int index
                                width: parent.width
                                height: Settings.row
                                StyledText { x: Settings.padding; anchors.verticalCenter: parent.verticalCenter; quiet: true; text: "Round " + (Timers.rounds.length - parent.index) }
                                StyledText { x: parent.width - width - Settings.padding; anchors.verticalCenter: parent.verticalCenter; text: Timers.tenths(parent.modelData) }
                            }
                        }
                    }

                    // ALARMS

                    Column {
                        visible: root.page == "alarm"
                        x: Settings.space1
                        width: parent.width - x * 2
                        Repeater {
                            model: Timers.alarms
                            ListRow {
                                id: row
                                required property var modelData
                                width: parent.width
                                text: Timers.clockText(modelData)
                                Keys.onDeletePressed: Timers.removeAlarm(modelData.id)
                                onClicked: Timers.setAlarm(modelData.id, modelData.next == 0)
                                StyledText { visible: row.modelData.next > 0; anchors.verticalCenter: parent.verticalCenter; quiet: true; text: "in " + Timers.lengthText(Math.max(1, Math.ceil((row.modelData.next - Clock.now) / 60000))) }
                                Button { anchors.verticalCenter: parent.verticalCenter; visible: row.lit || hovered; focusPolicy: Qt.NoFocus; small: true; kind: "quiet"; glyph: "delete"; tip: "Delete"; onClicked: Timers.removeAlarm(row.modelData.id) }
                                Switch { Accessible.name: "Alarm at " + row.text; anchors.verticalCenter: parent.verticalCenter; focusPolicy: Qt.NoFocus; on: row.modelData.next > 0; onToggle: Timers.setAlarm(row.modelData.id, row.modelData.next == 0) }
                            }
                        }
                        StyledText { visible: Timers.alarms.length == 0; x: Settings.padding; height: Settings.row; quiet: true; text: "No alarms yet." }
                    }
                    Row {
                        visible: root.page == "alarm"
                        x: Settings.space4
                        width: parent.width - x * 2
                        spacing: Settings.space2
                        Field {
                            id: when
                            focus: root.page == "alarm"
                            width: parent.width - add.width - parent.spacing
                            hint: "7:30"
                            onTextChanged: problem = ""
                            onAccepted: {
                                const time = Calculator.clock(text)
                                if (time) { Timers.addAlarm(time[0], time[1]); text = "" }
                                else if (text.trim() != "") problem = "Write a time, like 7:30."
                            }
                        }
                        Button { id: add; kind: "main"; text: "Add"; onClicked: when.accepted() }
                    }
                }
            }
        }
    }

    function begin() {
        const time = typed.trim() == "" ? { minutes: 10, name: "" } : wanted
        if (!time) return
        Timers.start(time.minutes, time.name)
        input.text = ""
    }
}
