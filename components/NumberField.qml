import QtQuick

import qs.config
import qs.utils

// An exact number with its unit. Click and type, simple calculations too, or drag sideways: 4 px is a step, with Shift
// ten, with Ctrl a tenth
Item {
    id: root

    property real value: 0
    property real from: 0
    property real to: 100
    property real step: 1
    property int decimals: 0
    property string unit: ""
    property var normal: undefined
    property var tone: Colors.plain
    readonly property real radius: Settings.radiusMd
    property bool typing: false

    signal moved(real value)

    implicitWidth: Settings.px(88)
    implicitHeight: Settings.control
    activeFocusOnTab: true

    function put(next) {
        const rounded = Number(Math.max(from, Math.min(to, next)).toFixed(decimals))
        if (isFinite(rounded) && rounded != value) moved(rounded)
    }

    // Numbers with + - * / and brackets, read by hand so nothing typed ever runs as code. NaN when it makes no sense
    function calculate(text) {
        const parts = text.replace(/,/g, ".").match(/\d+\.?\d*|\.\d+|[-+*/()]/g) ?? []
        if (parts.join("") != text.replace(/,/g, ".").replace(/\s/g, "")) return NaN
        let at = 0
        let sum = () => NaN
        const single = () => {
            const part = parts[at++]
            if (part == "-") return -single()
            if (part == "(") {
                const inside = sum()
                return parts[at++] == ")" ? inside : NaN
            }
            return part === undefined ? NaN : Number(part)
        }
        const product = () => {
            let result = single()
            while (parts[at] == "*" || parts[at] == "/") result = parts[at++] == "*" ? result * single() : result / single()
            return result
        }
        sum = () => {
            let result = product()
            while (parts[at] == "+" || parts[at] == "-") result = parts[at++] == "+" ? result + product() : result - product()
            return result
        }
        const result = sum()
        return at == parts.length ? result : NaN
    }

    function type() {
        typing = true
        input.text = value.toFixed(decimals)
        input.forceActiveFocus()
        input.selectAll()
    }

    function finish(keep) {
        if (!typing) return
        typing = false
        const result = calculate(input.text)
        if (keep && !isNaN(result)) put(result)
        if (input.activeFocus) root.forceActiveFocus(Qt.TabFocusReason)
    }

    Keys.onPressed: event => {
        const by = { [Qt.Key_Up]: 1, [Qt.Key_Right]: 1, [Qt.Key_Down]: -1, [Qt.Key_Left]: -1, [Qt.Key_PageUp]: 10, [Qt.Key_PageDown]: -10 }[event.key]
        if (by) put(value + by * step)
        else if (event.key == Qt.Key_Return || event.key == Qt.Key_Enter) type()
        else if (/^[0-9]$/.test(event.text)) { type(); input.text = event.text }
        else return
        event.accepted = true
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: area.containsMouse && !root.typing ? root.tone.controlHover : root.tone.control
        Behavior on color { ColorAnim {} }
    }

    TextInput {
        id: input
        visible: root.typing
        x: Settings.padding
        width: unitText.x - x - Settings.space1
        height: parent.height
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        font: shown.font
        renderType: Text.NativeRendering
        color: root.tone.text
        selectionColor: root.tone.selected
        selectedTextColor: root.tone.textOnSelected
        // Not onAccepted, which passes Enter on to the field around it and starts typing again
        Keys.onReturnPressed: root.finish(true)
        Keys.onEnterPressed: root.finish(true)
        onActiveFocusChanged: if (!activeFocus) root.finish(true)
        Keys.onEscapePressed: root.finish(false)
    }

    StyledText {
        id: shown
        visible: !root.typing
        x: Settings.padding
        anchors.verticalCenter: parent.verticalCenter
        tone: root.tone
        text: root.value.toFixed(root.decimals)
    }

    StyledText {
        id: unitText
        anchors.right: parent.right
        anchors.rightMargin: Settings.padding
        anchors.verticalCenter: parent.verticalCenter
        tone: root.tone
        quiet: true
        text: root.unit
    }

    Dragging { active: area.pressed && area.dragged; shape: Qt.SizeHorCursor }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: !root.typing
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.SizeHorCursor
        property real last: 0
        property real rest: 0
        property bool dragged: false

        onPressed: mouse => { last = mouse.x; rest = 0; dragged = false }
        onPositionChanged: mouse => {
            if (!pressed) return
            rest += mouse.x - last
            last = mouse.x
            const steps = Math.trunc(rest / Settings.dragDistance)
            if (steps == 0) return
            dragged = true
            rest -= steps * Settings.dragDistance
            root.put(root.value + steps * root.step * (mouse.modifiers & Qt.ShiftModifier ? 10 : mouse.modifiers & Qt.ControlModifier ? 0.1 : 1))
        }
        onReleased: if (!dragged && containsMouse) root.type()
        onDoubleClicked: if (root.normal !== undefined) { root.finish(false); root.put(root.normal) }
    }

    FocusRing { targetRadius: root.radius; tone: root.tone; shown: input.activeFocus || root.activeFocus }
}
