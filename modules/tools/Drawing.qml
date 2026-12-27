import QtQuick
import QtQuick.Shapes
import Quickshell

import qs.components
import qs.config
import qs.services

// Drawing on a screenshot: a pen, arrows, boxes, words, and a solid box that hides something for good. It's saved in
// the picture's own size
FloatingWindow {
    id: root

    property string file: ""
    property string tool: "pen"
    property bool red: true
    property var marks: []
    // { tool, red, points } or { tool, red, x, y, w, h, text }
    property var current: null
    readonly property color ink: red ? Colors.error : Colors.of(true).bg
    readonly property var tools: [
        { id: "pen", glyph: "pen", name: "Pen", key: "P" }, { id: "arrow", glyph: "arrow-up-right", name: "Arrow", key: "A" },
        { id: "box", glyph: "square", name: "Box", key: "B" }, { id: "text", glyph: "text-t", name: "Text", key: "T" }, { id: "hide", glyph: "eye-off", name: "Hide", key: "H" }
    ]

    signal finished()

    title: "Screenshot"
    color: Colors.bg
    implicitWidth: Math.max(Settings.px(560), Math.min(Settings.px(1200), picture.implicitWidth + Settings.space5 * 2))
    implicitHeight: Math.max(Settings.px(360), Math.min(Settings.px(800), picture.implicitHeight + tools.height + Settings.space5 * 3))
    minimumSize: Qt.size(Settings.px(480), Settings.px(280))
    onVisibleChanged: if (!visible) finished()

    function undo() { marks = marks.slice(0, -1) }
    function place(mark) { marks = marks.concat([mark]) }
    // Draws everything at the size of the picture and writes it to a file, then runs the rest
    function render(then) {
        writing.done()
        const out = root.file.replace(/( edited)?\.png$/, " edited.png")
        sheet.grabToImage(result => { if (result.saveToFile(out)) then(out) }, Qt.size(picture.implicitWidth, picture.implicitHeight))
    }
    function copy() { render(out => { Clipboard.hush(); Quickshell.execDetached(["sh", "-c", "wl-copy --type image/png < \"$1\"", "sh", out]); copier.say("Copied") }) }
    function save() { render(out => { Capture.save(out); saver.say("Saved") }) }

    Item {
        anchors.fill: parent
        focus: true
        id: keys
        Keys.onPressed: event => {
            const held = event.modifiers & Qt.ControlModifier
            if (held && event.key == Qt.Key_Z) root.undo()
            else if (held && event.key == Qt.Key_C) root.copy()
            else if (held && event.key == Qt.Key_S) root.save()
            else if (event.key == Qt.Key_Escape) root.finished()
            else if (!held && event.key == Qt.Key_R) root.red = !root.red
            else if (!held && root.tools.some(one => one.key == event.text.toUpperCase())) root.tool = root.tools.find(one => one.key == event.text.toUpperCase()).id
            else return
            event.accepted = true
        }

        Item {
            id: place
            readonly property real fit: Math.min(1, (parent.width - Settings.space5 * 2) / Math.max(1, sheet.width), (parent.height - tools.height - Settings.space5 * 3) / Math.max(1, sheet.height))
            anchors.horizontalCenter: parent.horizontalCenter
            y: (parent.height - tools.height - Settings.space5 - height) / 2
            width: sheet.width * fit
            height: sheet.height * fit

            // As large as the picture, and only shown smaller. Lines get thicker on a picture that is shown small
            Item {
                id: sheet
                readonly property real unit: 1 / Math.max(0.2, place.fit)
                width: Math.max(1, picture.implicitWidth)
                height: Math.max(1, picture.implicitHeight)
                scale: place.fit
                transformOrigin: Item.TopLeft

                Image { id: picture; source: root.file != "" ? "file://" + root.file : ""; cache: false }
                Repeater {
                    model: root.marks.concat(root.current ? [root.current] : [])
                    Loader {
                        required property var modelData
                        sourceComponent: ({ box: box, hide: hide, text: words })[modelData.tool] ?? line
                        property var mark: modelData
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: root.tool == "text" ? Qt.IBeamCursor : Qt.CrossCursor
                    preventStealing: true
                    onPressed: mouse => {
                        writing.done()
                        keys.forceActiveFocus()
                        const at = { x: mouse.x, y: mouse.y }
                        if (root.tool == "text") { writing.begin(mouse.x, mouse.y); mouse.accepted = false; return }
                        root.current = { tool: root.tool, color: root.ink, thick: Settings.px(4) * sheet.unit, start: at, points: [at], end: at }
                    }
                    onPositionChanged: mouse => {
                        if (!root.current) return
                        const at = { x: Math.max(0, Math.min(width, mouse.x)), y: Math.max(0, Math.min(height, mouse.y)) }
                        root.current = Object.assign({}, root.current, { end: at, points: root.tool == "pen" ? root.current.points.concat([at]) : [root.current.start, at] })
                    }
                    onReleased: {
                        const mark = root.current
                        root.current = null
                        if (mark && (mark.points.length > 1)) root.place(mark)
                    }
                }

                TextInput {
                    id: writing
                    visible: activeFocus || text != ""
                    font.family: Fonts.sans.name
                    font.pixelSize: Settings.px(24) * sheet.unit
                    font.weight: 500
                    font.variableAxes: ({ wght: 500 })
                    color: root.ink
                    onAccepted: { done(); keys.forceActiveFocus() }
                    Keys.onEscapePressed: { text = ""; keys.forceActiveFocus() }
                    function begin(x, y) { text = ""; this.x = x; this.y = y - height / 2; Qt.callLater(forceActiveFocus) }
                    function done() { if (text.trim() != "") root.place({ tool: "text", color: root.ink, x: x, y: y, size: font.pixelSize, text: text }); text = "" }
                }
            }
        }

        Component {
            id: line
            Shape {
                readonly property var arrow: {
                    if (mark.tool != "arrow") return []
                    const angle = Math.atan2(mark.end.y - mark.start.y, mark.end.x - mark.start.x), long = mark.thick * 4.5
                    return [-1, 0, 1].map(side => side == 0 ? Qt.point(mark.end.x, mark.end.y) : Qt.point(mark.end.x - long * Math.cos(angle + side * 0.6), mark.end.y - long * Math.sin(angle + side * 0.6)))
                }
                width: sheet.width
                height: sheet.height
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: mark.color; strokeWidth: mark.thick; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; PathPolyline { path: mark.points.map(at => Qt.point(at.x, at.y)) } }
                ShapePath { strokeColor: arrow.length ? mark.color : "transparent"; strokeWidth: mark.thick; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; PathPolyline { path: arrow } }
            }
        }
        component Area: Rectangle { x: Math.min(mark.start.x, mark.end.x); y: Math.min(mark.start.y, mark.end.y); width: Math.abs(mark.start.x - mark.end.x); height: Math.abs(mark.start.y - mark.end.y) }
        Component { id: box; Item { Area { color: "transparent"; border.color: mark.color; border.width: mark.thick } } }
        // Nothing of what is under it can be found again
        Component { id: hide; Item { Area { color: Colors.of(true).bg } } }
        Component { id: words; Text { x: mark.x; y: mark.y; text: mark.text; color: mark.color; textFormat: Text.PlainText; font.family: Fonts.sans.name; font.pixelSize: mark.size; font.weight: 500; font.variableAxes: ({ wght: 500 }) } }

        Rectangle {
            id: tools
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - height - Settings.space5
            width: row.width + Settings.space2 * 2
            height: row.height + Settings.space2 * 2
            radius: Settings.radiusLg
            color: Colors.surface
            Row {
                id: row
                anchors.centerIn: parent
                spacing: Settings.space1
                Repeater {
                    model: root.tools
                    Button { required property var modelData; readonly property bool on: modelData.id == root.tool; kind: on ? "main" : "quiet"; glyph: modelData.glyph; filled: on; tip: modelData.name; tipKeys: [modelData.key]; onClicked: root.tool = modelData.id }
                }
                Pressable {
                    width: Settings.control
                    height: Settings.control
                    tip: root.red ? "Red" : "Black"
                    tipKeys: ["R"]
                    onClicked: root.red = !root.red
                    background: Rectangle { radius: Settings.radiusMd; color: parent.lit ? Colors.plain.control : "transparent" }
                    contentItem: Item { Rectangle { anchors.centerIn: parent; width: Settings.px(16); height: width; radius: Settings.radiusSm; color: root.ink; border.width: root.red ? 0 : Settings.hairline; border.color: Colors.borderStrong } }
                }
                Item { width: Settings.space2; height: 1 }
                Button { kind: "quiet"; glyph: "arrow-undo"; tip: "Undo"; tipKeys: ["Ctrl", "Z"]; enabled: root.marks.length > 0; onClicked: root.undo() }
                Item { width: Settings.space2; height: 1 }
                Button { id: copier; text: "Copy"; onClicked: root.copy() }
                Button { id: saver; kind: "main"; text: "Save"; onClicked: root.save() }
            }
        }
    }
}
