import QtQuick

import qs.components
import qs.config
import qs.services

// One setting from the schema: its row with the control its type needs. Everything applies right away
SetRow {
    id: root

    required property var entry
    readonly property var value: Settings.value(entry.key)
    readonly property bool shortcut: entry.type == "shortcut"
    readonly property var options: (entry.options ?? []).map(option => ({ value: option.value, text: option.text, draw: option.draw }))
    function put(next) { Settings.set(entry.key, next) }

    label: entry.label
    detail: shortcut && Shortcuts.messageKey == entry.key && Shortcuts.message != "" ? Shortcuts.message + "." : entry.description ?? ""
    changed: Settings.isChanged(entry.key)
    normal: {
        const stock = entry.value
        if (entry.type == "bool") return stock ? "on" : "off"
        if (entry.type == "choice") return entry.options.find(option => option.value === stock)?.text ?? ""
        return shortcut ? Shortcuts.format(stock) : String(stock)
    }
    below: entry.drawn ?? false
    enabled: !entry.needs || Settings.value(entry.needs)
    opacity: enabled ? 1 : 0.5
    onReset: Settings.reset(entry.key)

    Loader {
        id: place
        // Without a width of its own it takes the control's
        Binding on width { when: root.below; value: root.width }
        sourceComponent: ({ bool: onOff, choice: root.entry.drawn ? drawn : root.options.length <= 4 ? few : many, int: number, text: words, path: words, color: color, shortcut: keys })[root.entry.type] ?? null
    }

    Component { id: onOff; Switch { on: root.value; onToggle: root.put(!root.value); Accessible.name: root.label } }
    Component { id: few; Choice { room: root.width; options: root.options; current: root.value; onPicked: value => root.put(value) } }
    Component { id: many; Dropdown { width: Settings.wide(160); options: root.options; current: root.value; onPicked: value => root.put(value) } }
    Component { id: drawn; Drawings { width: root.width; options: root.options; current: root.value; onPicked: value => root.put(value) } }
    Component {
        id: number
        Row {
            spacing: Settings.space3
            Ruler { width: Settings.px(160); anchors.verticalCenter: parent.verticalCenter; from: root.entry.min; to: root.entry.max; value: root.value; normal: root.entry.value; onMoved: value => root.put(value) }
            StyledText { width: Settings.wide(28); anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: root.value + (root.entry.unit ?? "") }
        }
    }
    Component {
        id: words
        Field {
            id: field
            width: Math.min(Settings.wide(240), root.width)
            text: root.value
            hint: root.entry.type == "path" ? "A folder" : root.label
            function save() { root.put(text) || (text = root.value) }
            onAccepted: save()
            onActiveFocusChanged: if (!activeFocus) save()
            Connections { target: root; function onValueChanged() { field.text = root.value } }
        }
    }
    Component {
        id: color
        Item {
            implicitWidth: Math.min(all.wanted, root.width)
            implicitHeight: all.height
            Flow {
                id: all
                readonly property int wanted: Settings.wide(88) + root.entry.colors.length * (Settings.controlSmall + spacing)
                width: parent.width
                layoutDirection: root.under ? Qt.LeftToRight : Qt.RightToLeft
                spacing: Settings.space1
                Field {
                    id: code
                    width: Settings.wide(88)
                    text: root.value
                    hint: "#rrggbb"
                    onAccepted: root.put(text.startsWith("#") ? text : "#" + text) || (text = root.value)
                    Connections { target: root; function onValueChanged() { code.text = root.value } }
                }
                Repeater {
                    model: root.under ? root.entry.colors : root.entry.colors.slice().reverse()
                    Pressable {
                        id: swatch
                        required property string modelData
                        width: Settings.controlSmall
                        height: Settings.control
                        Accessible.name: modelData
                        onClicked: root.put(modelData)
                        contentItem: Item {
                            Rectangle { anchors.centerIn: parent; width: swatch.modelData == root.value ? Settings.px(20) : Settings.px(14); height: width; radius: Settings.radiusSm; color: swatch.modelData; Rectangle { visible: swatch.modelData == root.value; anchors.centerIn: parent; width: Settings.px(6); height: width; color: Colors.contrast(swatch.modelData, Colors.of(false).surface) >= 3 ? Colors.of(false).surface : Colors.of(true).surface } }
                        }
                    }
                }
            }
        }
    }
    Component {
        id: keys
        Pressable {
            id: caps
            readonly property bool listening: Shortcuts.recording == root.entry.key
            width: inside.implicitWidth + edge * 2
            height: Settings.control
            tip: listening ? "" : "Click and press new keys or a side button. A right click takes them away"
            Accessible.name: root.label
            onClicked: listening ? Shortcuts.stopRecording() : Shortcuts.startRecording(root.entry.key)
            onRightClicked: { Shortcuts.stopRecording(); root.put("") }
            onActiveFocusChanged: if (!activeFocus && listening) Shortcuts.stopRecording()
            background: Rectangle { radius: caps.radius; color: caps.listening ? Colors.inverse : caps.lit ? Colors.plain.controlHover : "transparent" }
            // As much beside the keys as above them. Below its name the words line up with it, not the box around them
            readonly property int edge: listening || root.value == "" ? Settings.padding : Settings.space1
            x: root.under ? -edge : 0
            contentItem: Item {
                Row {
                    id: inside
                    x: root.under ? caps.edge : parent.width - width - caps.edge
                    anchors.verticalCenter: parent.verticalCenter
                    StyledText { visible: caps.listening || root.value == ""; kind: caps.listening ? "action" : "bodySm"; quiet: !caps.listening; color: caps.listening ? Colors.textOnInverse : Colors.muted; text: caps.listening ? "Press the keys" : "None" }
                    KeyCaps { visible: !caps.listening && root.value != ""; tone: Colors.plain; keys: root.value == "" ? [] : Shortcuts.keys(root.value) }
                }
            }
        }
    }
}
