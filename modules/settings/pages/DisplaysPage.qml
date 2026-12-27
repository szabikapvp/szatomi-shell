import QtQuick

import qs.components
import qs.config
import qs.services
import qs.utils
import "../../../services/DisplayLayout.js" as Arrange

// A plan of the displays with their sizes, on the cream. Below it is what belongs to the chosen one
Page {
    id: root

    property string chosen: ""
    readonly property var config: Displays.shown.find(config => config.key == chosen) ?? Displays.shown.find(config => config.name == Displays.mainScreen?.name) ?? Displays.shown[0] ?? null
    readonly property string key: config?.key ?? ""
    readonly property var monitor: Displays.monitors.find(monitor => monitor.name == config?.name) ?? null
    readonly property bool on: config != null && !config.disabled
    readonly property bool copying: config != null && config.mirror != ""
    readonly property bool several: Displays.shown.length > 1

    Component.onCompleted: Displays.identifiers++
    Component.onDestruction: Displays.identifiers--
    Binding { target: Displays; property: "highlighted"; value: root.several ? root.config?.name ?? "" : "" }

    Item {
        id: plan
        width: parent.width
        height: Settings.px(260)

        // Held while dragging, so the rest stays put as the bounds change
        property var frozen: null
        readonly property var bounds: frozen ?? measure()
        readonly property int edge: Settings.px(40)
        readonly property real fit: Math.min((width - edge * 2) / bounds.w, (height - edge * 2) / bounds.h)
        readonly property real across: (width - bounds.w * fit) / 2 - bounds.x * fit
        readonly property real down: (height - bounds.h * fit) / 2 - bounds.y * fit

        function measure() {
            const rects = Displays.arranged.map(config => Displays.rect(config))
            if (rects.length == 0) return { x: 0, y: 0, w: 1920, h: 1080 }
            const x = Math.min(...rects.map(r => r.x)), y = Math.min(...rects.map(r => r.y))
            return { x: x, y: y, w: Math.max(...rects.map(r => r.x + r.w)) - x, h: Math.max(...rects.map(r => r.y + r.h)) - y }
        }

        Repeater {
            // By key, so a box keeps the keyboard while its display moves
            model: Displays.arranged.map(config => config.key).sort().join("\n").split("\n").filter(key => key != "")

            Rectangle {
                id: tile
                required property string modelData
                readonly property var config: Displays.shown.find(config => config.key == modelData) ?? null
                readonly property var rect: config ? Displays.rect(config) : ({ x: 0, y: 0, w: 1, h: 1 })
                readonly property bool on: root.several && modelData == root.key
                readonly property var tone: on ? Colors.black : Colors.plain
                readonly property bool turned: (config?.transform ?? 0) % 2 == 1
                property bool dragging: false
                property point by: Qt.point(0, 0)

                // Two px between displays that touch
                x: plan.across + rect.x * plan.fit + by.x + 1
                y: plan.down + rect.y * plan.fit + by.y + 1
                width: rect.w * plan.fit - 2
                height: rect.h * plan.fit - 2
                z: dragging ? 1 : 0
                color: tone.fill
                Behavior on x { enabled: !tile.dragging; Anim {} }
                Behavior on y { enabled: !tile.dragging; Anim {} }
                Behavior on color { ColorAnim {} }

                activeFocusOnTab: root.several
                onActiveFocusChanged: if (activeFocus) root.chosen = modelData
                Accessible.role: Accessible.Button
                Accessible.name: config?.label ?? ""
                Keys.onPressed: event => {
                    const way = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[event.key]
                    if (!way) return
                    const spot = Arrange.step(tile.rect, Displays.others(modelData), way[0], way[1])
                    if (spot) Displays.moveTo(modelData, spot)
                    event.accepted = true
                }

                StyledText { id: name; x: Settings.space3; y: Settings.space2; width: parent.width - x * 2; elide: Text.ElideRight; kind: "action"; tone: tile.tone; text: tile.config?.label ?? "" }
                StyledText { visible: Displays.mainScreen?.name == tile.config?.name && y >= name.y + name.height; x: Settings.space3; y: parent.height - height - Settings.space2; width: parent.width - x * 2; elide: Text.ElideRight; quiet: true; tone: tile.tone; text: "The bar is here" }

                Dimension { y: -height - Settings.space1; width: parent.width; text: tile.config ? String(tile.turned ? tile.config.height : tile.config.width) : "" }
                // On the outer side, so it isn't on the next display
                Dimension {
                    standing: true
                    readonly property bool leftmost: tile.rect.x <= plan.bounds.x
                    visible: leftmost || tile.rect.x + tile.rect.w >= plan.bounds.x + plan.bounds.w
                    x: leftmost ? -width - Settings.space1 : parent.width + Settings.space1
                    height: parent.height
                    text: tile.config ? String(tile.turned ? tile.config.width : tile.config.height) : ""
                }

                Dragging { active: tile.dragging }
                MouseArea {
                    id: area
                    property point start
                    anchors.fill: parent
                    enabled: root.several
                    preventStealing: true
                    cursorShape: Qt.OpenHandCursor
                    onPressed: mouse => { root.chosen = tile.modelData; start = mapToItem(plan, mouse.x, mouse.y) }
                    onPositionChanged: mouse => {
                        if (!pressed) return
                        const at = mapToItem(plan, mouse.x, mouse.y)
                        if (!tile.dragging && Math.hypot(at.x - start.x, at.y - start.y) < Settings.dragDistance) return
                        if (!tile.dragging) { plan.frozen = plan.bounds; tile.dragging = true }
                        tile.by = Qt.point(at.x - start.x, at.y - start.y)
                    }
                    onReleased: if (tile.dragging) drop()
                    onCanceled: if (tile.dragging) drop()
                    // Lands touching the nearest display, lined up with it when it's close enough
                    function drop() {
                        const dropped = Object.assign({}, tile.rect, { x: tile.rect.x + tile.by.x / plan.fit, y: tile.rect.y + tile.by.y / plan.fit })
                        const reach = Settings.px(12) / plan.fit
                        tile.dragging = false
                        plan.frozen = null
                        Displays.moveTo(tile.modelData, Arrange.snap(dropped, Displays.others(tile.modelData), reach))
                        tile.by = Qt.point(0, 0)
                    }
                }
                FocusRing { targetRadius: 0; tone: Colors.ground; shown: tile.activeFocus && !area.pressed }
            }
        }
    }

    Group {
        visible: root.several
        title: "All displays"
        SetRow {
            label: "Picture"
            Dropdown {
                width: Settings.wide(200)
                options: [{ value: "", text: "Each has its own" }].concat(Displays.shown.filter(config => !config.disabled).map(config => ({ value: config.key, text: "The same as " + config.label })))
                current: Displays.mirrorSource
                onPicked: value => Displays.setMirrorSource(value)
            }
        }
        // One that is off isn't in the plan
        Repeater {
            model: Displays.shown.filter(config => config.disabled || config.mirror != "")
            SetRow {
                required property var modelData
                line: true
                label: modelData.label
                detail: modelData.disabled ? "It is off." : "It shows the same picture."
                Button { text: modelData.disabled ? "Turn on" : "Choose"; onClicked: modelData.disabled ? Displays.setEnabled(modelData.key, true) : root.chosen = modelData.key }
            }
        }
    }

    Group {
        visible: root.config != null
        title: root.config?.label ?? ""

        SetRow {
            visible: root.several
            label: "Use this display"
            detail: Displays.isLastOn(root.key) ? (Displays.mirroring ? "The others show its picture, so it stays on." : "It's the only one in use, so it stays on.") : ""
            Switch { on: root.on; enabled: !Displays.isLastOn(root.key); onToggle: Displays.setEnabled(root.key, !root.on); Accessible.name: "Use this display" }
        }
        SetRow {
            visible: root.several && root.on && !root.copying
            line: true
            label: "The bar is here"
            detail: "The control center and notifications too."
            readonly property bool main: Displays.mainScreen?.name == root.config?.name
            Switch { on: parent.parent.main; enabled: !on; onToggle: Settings.set("mainDisplay", root.key); Accessible.name: "The bar is here" }
        }
        SetRow {
            visible: root.on
            line: root.several
            label: "Resolution"
            Dropdown {
                width: Settings.wide(200)
                // Displays list their own size first
                options: (root.config?.modes ?? []).filter((mode, i, modes) => modes.findIndex(other => other.width == mode.width && other.height == mode.height) == i)
                    .map((mode, i) => ({ value: mode.width + "x" + mode.height, text: `${mode.width} × ${mode.height}` + (i == 0 ? ", its own" : "") }))
                current: root.config ? root.config.width + "x" + root.config.height : ""
                onPicked: value => Displays.setResolution(root.key, value)
            }
        }
        SetRow {
            visible: root.on
            line: true
            label: "Refresh rate"
            Dropdown {
                width: Settings.wide(200)
                options: (root.config?.modes ?? []).filter(mode => mode.width == root.config.width && mode.height == root.config.height).map(mode => mode.refresh)
                    .concat(root.config ? [root.config.refresh] : []).filter((rate, i, rates) => rates.indexOf(rate) == i).sort((a, b) => b - a)
                    .map(rate => ({ value: rate, text: (Number.isInteger(rate) ? rate : rate.toFixed(2)) + " Hz" }))
                current: root.config?.refresh
                onPicked: value => Displays.change(root.key, { refresh: value })
            }
        }
        // One that copies another shows that one's picture, so it has no size or rotation of its own
        SetRow {
            visible: root.on && !root.copying
            line: true
            label: "Size"
            detail: "Of everything on this display. Only sizes that keep text sharp."
            Dropdown { width: Settings.wide(200); options: root.config ? Displays.scales(root.config).map(scale => ({ value: scale, text: Math.round(scale * 100) + "%" })) : []; current: root.config?.scale; onPicked: value => Displays.change(root.key, { scale: value }) }
        }
        SetRow {
            visible: root.on && !root.copying
            line: true
            label: "Rotation"
            Dropdown {
                width: Settings.wide(200)
                options: ["None", "90°", "180°", "270°"].map((text, i) => ({ value: i, text: text })).concat(root.config?.transform >= 4 ? [{ value: root.config.transform, text: "Flipped" }] : [])
                current: root.config?.transform
                onPicked: value => Displays.change(root.key, { transform: value })
            }
        }
        SetRow {
            visible: Brightness.available && root.config?.name == Displays.mainScreen?.name
            line: true
            label: "Brightness"
            Row {
                spacing: Settings.space3
                Ruler { width: Settings.px(160); anchors.verticalCenter: parent.verticalCenter; from: Settings.brightnessMin; value: Brightness.level; onMoved: value => Brightness.setLevel(value) }
                StyledText { width: Settings.wide(40); horizontalAlignment: Text.AlignRight; text: Brightness.level + "%" }
            }
        }
    }

    Group {
        visible: root.monitor != null
        title: "About it"
        Repeater {
            model: [
                ["Port", root.monitor?.name], ["Maker", root.monitor?.make], ["Model", root.monitor?.model],
                // In millimetres, but people know screens by their diagonal in inches
                ["Diagonal", root.monitor?.physicalWidth > 0 ? (Math.hypot(root.monitor.physicalWidth, root.monitor.physicalHeight) / 25.4).toFixed(1) + "″" : ""]
            ].filter(row => row[1])
            SetRow { required property var modelData; required property int index; line: index > 0; label: modelData[0]; StyledText { quiet: true; text: modelData[1] } }
        }
    }

    Row {
        visible: Displays.saved
        Button { tone: Colors.ground; text: "Forget these changes"; tip: "Back to what the Hyprland config says"; onClicked: Displays.useConfig() }
    }
}
