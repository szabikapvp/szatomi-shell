import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.components
import qs.config
import qs.services

// Choosing an area, a window or a display on a picture of the screen that stands still. For a screenshot letting go
// takes it. For a recording the area stays, and the red button starts
PanelWindow {
    id: root

    required property var modelData
    readonly property bool main: display == Capture.display
    readonly property string display: modelData.name
    readonly property bool record: Capture.kind == "record"
    readonly property string mode: Capture.mode
    // Texts and codes are read from an area too
    readonly property bool drawn: !["window", "display"].includes(mode)

    property rect area: Qt.rect(0, 0, 0, 0)
    property point start
    property bool dragging: false
    property point pointer: Qt.point(-1, -1)
    readonly property var pointed: mode == "window" ? Capture.windows.find(one => one.display == display && pointer.x >= one.x && pointer.y >= one.y && pointer.x < one.x + one.w && pointer.y < one.y + one.h) ?? null : null
    readonly property rect chosen: {
        if (mode == "display") return main ? Qt.rect(0, 0, width, height) : Qt.rect(0, 0, 0, 0)
        if (mode != "window") return area
        const one = pointed ?? (main && pointer.x < 0 ? Capture.windows.find(one => one.display == display) : null)
        if (!one) return Qt.rect(0, 0, 0, 0)
        const x = Math.max(0, one.x), y = Math.max(0, one.y)
        return Qt.rect(x, y, Math.min(width, one.x + one.w) - x, Math.min(height, one.y + one.h) - y)
    }
    readonly property bool any: chosen.width > 0 && chosen.height > 0

    screen: modelData
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function finish() { if (any) Capture.take(display, chosen) }
    function between(a, b) { return Qt.rect(Math.min(a.x, b.x), Math.min(a.y, b.y), Math.abs(a.x - b.x), Math.abs(a.y - b.y)) }
    function nudge(dx, dy, resize) {
        if (!drawn) return
        // The keyboard starts with the last area, or one in the middle
        if (!any) { const last = Capture.last; area = last.width > 0 && last.x + last.width <= width && last.y + last.height <= height ? last : Qt.rect(width / 4, height / 4, width / 2, height / 2); return }
        const w = resize ? Math.max(1, Math.min(width - area.x, area.width + dx)) : area.width
        const h = resize ? Math.max(1, Math.min(height - area.y, area.height + dy)) : area.height
        const x = resize ? area.x : Math.max(0, Math.min(width - w, area.x + dx)), y = resize ? area.y : Math.max(0, Math.min(height - h, area.y + dy))
        start = Qt.point(start.x + x - area.x, start.y + y - area.y)
        area = Qt.rect(x, y, w, h)
    }

    Item {
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            const step = event.modifiers & Qt.ShiftModifier ? 10 : 1, resize = event.modifiers & Qt.ControlModifier
            const way = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[event.key]
            if (event.key == Qt.Key_Escape) Capture.cancel()
            else if (event.key == Qt.Key_Return || event.key == Qt.Key_Enter) root.finish()
            else if (way) root.nudge(way[0] * step, way[1] * step, resize)
            else if (event.key == Qt.Key_Tab || event.key == Qt.Key_Backtab) {
                const at = Capture.modes.findIndex(one => one.id == root.mode), count = Capture.modes.length
                Capture.mode = Capture.modes[(at + (event.key == Qt.Key_Tab ? 1 : count - 1)) % count].id
            } else if (Capture.modes[event.key - Qt.Key_1]) Capture.mode = Capture.modes[event.key - Qt.Key_1].id
            else return
            event.accepted = true
        }

        Image { anchors.fill: parent; cache: false; source: `file://${Capture.picture(root.display)}?${Capture.stamp}`; sourceSize: undefined }

        // Darker everywhere but on the chosen part
        component Shade: Rectangle { color: Colors.veil.fill }
        Shade { width: parent.width; height: root.any ? root.chosen.y : parent.height }
        Shade { visible: root.any; y: root.chosen.y + root.chosen.height; width: parent.width; height: parent.height - y }
        Shade { visible: root.any; y: root.chosen.y; width: root.chosen.x; height: root.chosen.height }
        Shade { visible: root.any; x: root.chosen.x + root.chosen.width; y: root.chosen.y; width: parent.width - x; height: root.chosen.height }
        // Around it, because on something black the darkening can't be seen. On something white the line can't, but the darkening can
        Rectangle {
            visible: root.any
            x: root.chosen.x - border.width
            y: root.chosen.y - border.width
            width: root.chosen.width + border.width * 2
            height: root.chosen.height + border.width * 2
            color: "transparent"
            border.width: Settings.px(2)
            border.color: Colors.veil.text
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: root.drawn ? Qt.CrossCursor : Qt.PointingHandCursor
            onPressed: mouse => {
                if (mouse.button == Qt.RightButton) { Capture.cancel(); return }
                root.start = Qt.point(mouse.x, mouse.y)
                if (root.drawn) { root.dragging = true; root.area = Qt.rect(mouse.x, mouse.y, 0, 0) }
            }
            onPositionChanged: mouse => {
                root.pointer = Qt.point(mouse.x, mouse.y)
                // The key arrives at the display the pointer is on
                Capture.display = root.display
                if (root.dragging) root.area = root.between(root.start, Qt.point(Math.max(0, Math.min(width, mouse.x)), Math.max(0, Math.min(height, mouse.y))))
            }
            onReleased: mouse => {
                if (mouse.button == Qt.RightButton) return
                const drew = root.dragging
                root.dragging = false
                // A click without moving isn't an area
                if (drew && (root.area.width < Settings.dragDistance || root.area.height < Settings.dragDistance)) { root.area = Qt.rect(0, 0, 0, 0); return }
                if (!root.record) root.finish()
            }
        }

        // Above and on the left of the area, on the other side when there's no room, and in it only when neither has any
        Dimension {
            id: across
            readonly property bool over: root.chosen.y >= height + Settings.space2
            readonly property bool under: !over && root.chosen.y + root.chosen.height + Settings.space2 + height <= parent.height
            visible: root.any && root.drawn
            tone: Colors.veil
            x: root.chosen.x
            y: over ? root.chosen.y - height - Settings.space2 : under ? root.chosen.y + root.chosen.height + Settings.space2 : root.chosen.y + Settings.space2
            width: root.chosen.width
            text: String(Math.round(root.chosen.width * root.modelData.devicePixelRatio))
        }
        Dimension {
            id: down
            readonly property bool before: root.chosen.x >= width + Settings.space2
            readonly property bool after: !before && root.chosen.x + root.chosen.width + Settings.space2 + width <= parent.width
            visible: root.any && root.drawn
            standing: true
            tone: Colors.veil
            x: before ? root.chosen.x - width - Settings.space2 : after ? root.chosen.x + root.chosen.width + Settings.space2 : root.chosen.x + Settings.space2
            y: root.chosen.y
            height: root.chosen.height
            text: String(Math.round(root.chosen.height * root.modelData.devicePixelRatio))
        }

        // Below the area, above it when there's no room, and in it when it's as high as the screen. Never over a line that
        // says how large the area is
        Rectangle {
            id: tools
            readonly property int edge: Settings.bar + Settings.barGap + Settings.space3
            readonly property int far: parent.height - height - Settings.space3
            readonly property int below: root.chosen.y + root.chosen.height + Settings.space3 + (across.under ? across.height + Settings.space2 : 0)
            readonly property int above: root.chosen.y - height - Settings.space3 - (across.over ? Settings.px(24) : 0)
            readonly property bool within: !alone && below > far && above < 0
            // An area too narrow for it: beside it
            readonly property int toRight: root.chosen.x + root.chosen.width + Settings.space3 + (down.after ? down.width + Settings.space2 : 0)
            readonly property int toLeft: root.chosen.x - width - Settings.space3 - (down.before ? down.width + Settings.space2 : 0)
            readonly property bool beside: within && root.chosen.width < width + Settings.space6 * 2
            readonly property bool alone: !root.any || !root.drawn
            visible: root.main
            x: alone ? (parent.width - width) / 2
                : beside && toRight + width + Settings.space3 <= parent.width ? toRight
                : beside && toLeft >= Settings.space3 ? toLeft
                : Math.max(Settings.space3, Math.min(parent.width - width - Settings.space3, root.chosen.x + (root.chosen.width - width) / 2))
            y: alone ? parent.height - height - edge
                : below <= far ? below : above >= 0 ? above : Math.min(far, root.chosen.y + root.chosen.height - height - Settings.space3)
            width: row.width + Settings.space2 * 2
            height: row.height + Settings.space2 * 2
            radius: Settings.radiusLg
            color: Colors.surface
            opacity: root.dragging ? 0.999 : 1

            MouseArea { anchors.fill: parent; cursorShape: Qt.ArrowCursor }
            Row {
                id: row
                anchors.centerIn: parent
                spacing: Settings.space1
                Repeater {
                    model: Capture.modes
                    Button {
                        required property var modelData
                        required property int index
                        readonly property bool on: modelData.id == root.mode
                        kind: on ? "main" : "quiet"
                        glyph: modelData.glyph
                        filled: on
                        tip: modelData.name
                        tipKeys: [String(index + 1)]
                        focusPolicy: Qt.NoFocus
                        onClicked: { Capture.mode = modelData.id; root.area = Qt.rect(0, 0, 0, 0) }
                    }
                }
                Item { visible: root.record; width: Settings.space2; height: 1 }
                MainButton { visible: root.record; enabled: root.any; opacity: enabled ? 1 : 0.5; glyph: "record"; tip: "Start recording"; focusPolicy: Qt.NoFocus; implicitWidth: Settings.control; onClicked: root.finish() }
            }
        }
    }
}
