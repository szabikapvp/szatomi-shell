import QtQuick

import qs.components
import qs.config
import qs.services
import qs.utils
import "Layout.js" as Layout

// The boxes on their cells. Holding one starts rearranging: it lifts out and leaves a dashed line, its corner changes
// its size, and what isn't on the board waits in a list below. The pointer is watched from above all boxes, so it works
// the same for each of them, whatever it does with a click
Item {
    id: root

    property var saved: null
    property bool arranging: false

    signal changed(var layout)
    signal pageRequested(string page)
    signal done()

    // On the wallpaper it's as large as the display, and empty rows stay
    property bool free: false
    property int columns: Settings.controlCenterColumns
    property int most: 12
    readonly property Catalog catalog: Catalog { columns: root.columns; rows: root.most }
    readonly property int cell: Settings.cell
    // Between two boxes. On the wallpaper they share what whole cells leave over
    property real across: Settings.space3
    property real down: Settings.space3
    readonly property int gap: Settings.space3
    // From one cell to the next
    readonly property real pitchX: cell + across
    readonly property real pitchY: cell + down
    function leftOf(x) { return Math.round(x * pitchX) }
    function topOf(y) { return Math.round(y * pitchY) }
    function wideOf(w) { return Math.round(w * pitchX - across) }
    function highOf(h) { return Math.round(h * pitchY - down) }

    readonly property var layout: Layout.clean(saved ?? catalog.stock, type => catalog.find(type), columns, most, free)
    property var preview: null
    readonly property var shown: preview ?? layout
    // Its size only follows what is saved and waits for the hand to let go, so nothing moves away under it. `spread` is
    // the free row to drop something into, and the list
    property bool spread: false
    readonly property int used: Math.max(1, ...layout.map(box => box.y + box.h))
    readonly property int rows: free ? most : spread ? Math.min(most, used + 1) : used
    readonly property var waiting: catalog.entries.filter(entry => !layout.some(box => box.type == entry.type))

    property string lifted: ""
    property string sizing: ""
    property string chosen: ""
    property var origin: null
    property point grab

    implicitWidth: wideOf(columns)
    implicitHeight: highOf(rows) + (shelf.visible && !free ? gap + shelf.height : 0)

    onArrangingChanged: {
        if (!arranging) { drop(false); chosen = "" }
        spread = arranging && !touch.active
    }

    function find(type) { return shown.find(box => box.type == type) ?? null }
    function save(next) { changed(free ? next : Layout.pack(next)) }
    function cellAt(x, y) { return { x: Math.floor((x + across / 2) / pitchX), y: Math.floor((y + down / 2) / pitchY) } }
    function boxAt(x, y) { const at = cellAt(x, y); return shown.find(box => at.x >= box.x && at.x < box.x + box.w && at.y >= box.y && at.y < box.y + box.h) ?? null }
    function overShelf(x, y) { return shelf.visible && shelf.contains(shelf.mapFromItem(root, x, y)) }
    function onCorner(box, x, y) {
        const reach = Settings.px(24)
        return catalog.find(box.type).sizes.length > 1 && x > leftOf(box.x) + wideOf(box.w) - reach && y > topOf(box.y) + highOf(box.h) - reach
    }

    function lift(box, x, y) {
        origin = box
        lifted = box.type
        chosen = box.type
        grab = Qt.point(x - leftOf(box.x), y - topOf(box.y))
        hand = Qt.point(x - grab.x, y - grab.y)
    }
    property point hand

    property point last
    function drag(x, y) {
        last = Qt.point(x, y)
        hand = Qt.point(x - grab.x, y - grab.y)
        // Over the list it's on its way off the board
        if (free ? overShelf(x, y) : spread && y > rows * pitchY) { preview = layout.filter(box => box.type != lifted); return }
        // One from the list gets the first of its sizes that has room there
        const sizes = origin.x >= 0 ? [[origin.w, origin.h]] : catalog.find(lifted).sizes
        for (const size of sizes) {
            const next = Layout.move(layout, { type: lifted, x: Math.round(hand.x / pitchX), y: Math.round(hand.y / pitchY), w: size[0], h: size[1] }, columns, rows)
            if (next) { preview = next; return }
        }
    }
    // The board slid under the hand
    function slid(by) { if (lifted != "") drag(last.x, last.y + by) }

    function drop(keep) {
        if (keep && preview) save(preview)
        preview = null
        lifted = ""
        sizing = ""
        origin = null
    }

    function add(type) { const place = Layout.spot(type, catalog.find(type).sizes, layout, columns, most); if (place) { save(layout.concat([place])); chosen = type } }
    function remove(type) { save(layout.filter(box => box.type != type)); chosen = "" }

    // THE GRID

    Item {
        opacity: root.arranging ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { Fade {} }
        x: -Math.round(root.across / 2)
        y: -Math.round(root.down / 2)
        Repeater {
            model: root.columns + 1
            Rectangle { required property int index; x: root.leftOf(index) - (index == root.columns ? 1 : 0); width: Settings.hairline; height: root.topOf(root.rows); color: Colors.ground.line }
        }
        Repeater {
            model: root.rows + 1
            Rectangle { required property int index; y: root.topOf(index) - (index == root.rows ? 1 : 0); height: Settings.hairline; width: root.leftOf(root.columns); color: Colors.ground.line }
        }
    }

    // Where it will land, when that's somewhere else than where it came from
    Rectangle {
        readonly property var target: root.lifted != "" ? root.find(root.lifted) : null
        visible: target != null && root.origin != null && (target.x != root.origin.x || target.y != root.origin.y)
        x: root.leftOf(target?.x ?? 0)
        y: root.topOf(target?.y ?? 0)
        width: root.wideOf(target?.w ?? 1)
        height: root.highOf(target?.h ?? 1)
        radius: Settings.radiusBox
        color: Colors.ground.control
    }

    Dashed {
        visible: root.lifted != "" && root.origin != null && root.origin.x >= 0
        x: root.leftOf(root.origin?.x ?? 0)
        y: root.topOf(root.origin?.y ?? 0)
        width: root.wideOf(root.origin?.w ?? 1)
        height: root.highOf(root.origin?.h ?? 1)
        radius: Settings.radiusBox
    }

    // THE BOXES

    // One for every box there is, so it stays the same while it moves
    Repeater {
        id: cells
        model: root.catalog.entries

        Item {
            id: place
            required property var modelData
            readonly property string type: modelData.type
            readonly property var box: root.find(type)
            readonly property bool up: root.lifted == type
            property var last: box ?? { x: 0, y: 0, w: modelData.sizes[0][0], h: modelData.sizes[0][1] }
            onBoxChanged: if (box) last = box
            readonly property alias item: loader.item

            visible: box != null || up
            x: up ? root.hand.x : across.value
            y: up ? root.hand.y : down.value
            width: wide.value
            height: high.value
            z: up ? 2 : root.sizing == type ? 1 : 0
            scale: up ? 1.03 : 1
            Behavior on scale { Anim {} }

            // Let go, it falls from the hand into its place
            onUpChanged: if (!up) {
                across.value = root.hand.x; down.value = root.hand.y
                across.kind = down.kind = "bounce"
                across.animate(); down.animate()
            }
            component Side: Spring { instant: Settings.still || !root.arranging || !place.visible; onSettled: kind = "small" }
            Side { id: across; to: root.leftOf(place.last.x) }
            Side { id: down; to: root.topOf(place.last.y) }
            Side { id: wide; to: root.wideOf(place.last.w) }
            Side { id: high; to: root.highOf(place.last.h) }

            Loader {
                id: loader
                anchors.fill: parent
                active: place.visible
                source: place.modelData.file
                enabled: !root.arranging
                onLoaded: {
                    item.w = Qt.binding(() => place.last.w)
                    item.h = Qt.binding(() => place.last.h)
                }
            }
            Connections {
                target: loader.item
                ignoreUnknownSignals: true
                function onPageRequested(page) { root.pageRequested(page) }
                function onDone() { root.done() }
            }

            // The corner to pull, as three squares
            Row {
                visible: root.arranging && !place.up && place.modelData.sizes.length > 1
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: Settings.px(8)
                spacing: Settings.dot(1)
                layoutDirection: Qt.RightToLeft
                Repeater {
                    model: 3
                    Column {
                        required property int index
                        anchors.bottom: parent.bottom
                        spacing: Settings.dot(1)
                        Repeater { model: 3 - parent.index; Rectangle { width: Settings.dot(2); height: width; color: loader.item?.on ? Colors.black.muted : Colors.muted } }
                    }
                }
            }

            FocusRing { targetRadius: Settings.radiusBox; tone: Colors.ground; shown: root.arranging && root.chosen == place.type && root.byKeys }
        }
    }

    // How large it is now, in cells
    Item {
        id: measures
        readonly property var box: root.sizing != "" ? root.find(root.sizing) : null
        visible: box != null
        z: 3
        x: root.leftOf(box?.x ?? 0)
        y: root.topOf(box?.y ?? 0)
        width: root.wideOf(box?.w ?? 1)
        height: root.highOf(box?.h ?? 1)
        Dimension { y: -height + Settings.px(2); width: parent.width; text: `${measures.box?.w} × ${measures.box?.h}` }
        Dimension { standing: true; x: -width + Settings.px(2); height: parent.height; text: "" }
    }

    // WHAT ISN'T ON THE BOARD

    Rectangle {
        id: shelf
        visible: root.spread && (root.waiting.length > 0 || root.free)
        z: root.free ? 1 : 0
        // On the wallpaper it's on the side with fewer boxes, and only a place to drop one while one is held
        readonly property bool drops: root.free && root.lifted != ""
        readonly property bool toLeft: root.layout.filter(box => box.x + box.w / 2 > root.columns / 2).length > root.layout.length / 2
        x: !root.free ? 0 : drops ? Math.round((parent.width - width) / 2) : toLeft ? 0 : parent.width - width
        y: !root.free ? root.topOf(root.rows) : drops ? parent.height - height : 0
        width: root.free ? Settings.wide(260) : parent.width
        height: drops ? Settings.row + Settings.space1 * 2 : Math.min(names.height, root.free ? parent.height - top.height - Settings.space1 * 2 : Settings.row * 4.5) + top.height + Settings.space1 * 2
        radius: Settings.radiusBox
        color: Colors.surface

        StyledText { visible: shelf.drops; anchors.centerIn: parent; text: "Drop it here to take it off" }
        Item {
            id: top
            visible: root.free && !shelf.drops
            width: parent.width
            height: root.free ? Settings.control + Settings.space3 : 0
            StyledText { x: Settings.space3; y: Settings.space2 + Math.round((Settings.control - height) / 2); kind: "h3"; text: "Widgets" }
            Button { x: parent.width - width - Settings.space2; y: Settings.space2; kind: "main"; text: "Done"; onClicked: root.arranging = false }
        }
        Scroller {
            id: shelfView
            visible: !shelf.drops
            anchors.fill: parent
            anchors.margins: Settings.space1
            anchors.topMargin: Settings.space1 + top.height
            contentHeight: names.height
            Column {
                id: names
                width: parent.width
                Repeater {
                    model: root.waiting
                    ListRow {
                        required property var modelData
                        width: names.width
                        glyph: modelData.glyph
                        text: modelData.name
                        side: modelData.sizes.map(size => size[0] + " × " + size[1]).slice(0, 1).join("")
                        onClicked: root.add(modelData.type)
                    }
                }
            }
        }
    }

    // THE HAND

    Item {
        anchors.fill: parent
        z: 10

        Dragging { active: root.lifted != "" }
        Dragging { active: root.sizing != ""; shape: Qt.SizeFDiagCursor }
        // Otherwise the boxes say it themselves
        Item {
            anchors.fill: parent
            visible: root.arranging
            HoverHandler {
                readonly property point at: point.position
                readonly property bool aside: root.overShelf(at.x, at.y)
                readonly property var box: aside ? null : root.boxAt(at.x, at.y)
                cursorShape: aside ? Qt.PointingHandCursor : !box ? Qt.ArrowCursor : root.onCorner(box, at.x, at.y) ? Qt.SizeFDiagCursor : Qt.OpenHandCursor
            }
        }

        PointHandler {
            id: touch
            acceptedButtons: Qt.LeftButton
            property bool moved: false
            property var pressedBox: null
            property bool corner: false
            property string fromShelf: ""

            onActiveChanged: {
                if (active) {
                    const at = point.position
                    moved = false
                    pressedBox = root.free && root.overShelf(at.x, at.y) ? null : root.boxAt(at.x, at.y)
                    corner = root.arranging && pressedBox != null && root.onCorner(pressedBox, at.x, at.y)
                    const row = shelf.visible && shelf.contains(shelf.mapFromItem(parent, at.x, at.y)) ? Math.floor((at.y - shelf.y - top.height - Settings.space1 + shelfView.contentY) / Settings.row) : -1
                    fromShelf = root.waiting[row]?.type ?? ""
                    root.byKeys = false
                    if (!root.arranging && pressedBox) hold.restart()
                } else {
                    hold.stop()
                    if (root.lifted != "" || root.sizing != "") root.drop(true)
                    root.spread = root.arranging
                }
            }
            onPointChanged: {
                if (!active) return
                const at = point.position
                const far = Math.hypot(at.x - point.pressPosition.x, at.y - point.pressPosition.y) >= Settings.dragDistance
                if (far && !moved) {
                    moved = true
                    hold.stop()
                    const start = point.pressPosition
                    if (root.arranging && root.lifted == "" && root.sizing == "") {
                        if (corner) root.sizing = pressedBox.type
                        else if (pressedBox) root.lift(pressedBox, start.x, start.y)
                        else if (fromShelf != "") {
                            const size = root.catalog.find(fromShelf).sizes[0]
                            root.origin = { type: fromShelf, x: -1, y: -1, w: size[0], h: size[1] }
                            root.grab = Qt.point(root.wideOf(size[0]) / 2, root.highOf(size[1]) / 2)
                            root.hand = Qt.point(at.x - root.grab.x, at.y - root.grab.y)
                            root.lifted = root.chosen = fromShelf
                        }
                    }
                }
                if (root.lifted != "" && moved) root.drag(at.x, at.y)
                else if (root.sizing != "") {
                    const box = root.layout.find(one => one.type == root.sizing)
                    root.preview = Layout.resize(root.layout, root.sizing, root.catalog.find(root.sizing).sizes, (at.x + root.across) / root.pitchX - box.x, (at.y + root.down) / root.pitchY - box.y, root.columns, root.most)
                }
            }
        }

        Timer {
            id: hold
            interval: 500
            onTriggered: {
                if (!touch.pressedBox) return
                root.arranging = true
                root.lift(touch.pressedBox, touch.point.pressPosition.x, touch.point.pressPosition.y)
            }
        }
    }

    // THE KEYBOARD

    // Arrows go to the nearest box that way. While rearranging they move the chosen one, plus and minus change its size,
    // Delete takes it off
    property bool byKeys: false
    readonly property var order: shown.slice().sort((a, b) => a.y - b.y || a.x - b.x)

    function itemOf(type) {
        for (let i = 0; i < cells.count; i++) if (cells.itemAt(i)?.type == type) return cells.itemAt(i).item
        return null
    }
    function current() { return order.find(box => itemOf(box.type)?.activeFocus)?.type ?? "" }
    function takesKeys(box) { return (itemOf(box.type)?.focusPolicy ?? Qt.NoFocus) != Qt.NoFocus }
    function enter() { const first = order.find(takesKeys); if (first) itemOf(first.type).forceActiveFocus(Qt.TabFocusReason) }

    // Says whether there was a box that way
    function go(dx, dy) {
        const from = find(current())
        if (!from) { enter(); return true }
        const middle = box => ({ x: box.x + box.w / 2, y: box.y + box.h / 2 })
        const start = middle(from)
        let best = null, least = Infinity
        for (const box of order) {
            if (box.type == from.type || !takesKeys(box)) continue
            const at = middle(box)
            const along = (at.x - start.x) * dx + (at.y - start.y) * dy
            const across = Math.abs((at.x - start.x) * dy) + Math.abs((at.y - start.y) * dx)
            if (along > 0 && along + across * 2 < least) { best = box; least = along + across * 2 }
        }
        if (best) itemOf(best.type).forceActiveFocus(Qt.TabFocusReason)
        return best != null
    }

    function key(event) {
        if (!arranging) return false
        byKeys = true
        const box = layout.find(one => one.type == chosen)
        const by = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[event.key]
        if (event.key == Qt.Key_Tab || event.key == Qt.Key_Backtab) {
            const at = order.findIndex(one => one.type == chosen)
            chosen = order[(at + (event.key == Qt.Key_Tab ? 1 : -1) + order.length) % order.length]?.type ?? ""
        } else if (!box) return false
        else if (by) { const next = Layout.move(layout, Object.assign({}, box, { x: box.x + by[0], y: box.y + by[1] }), columns, rows); if (next) save(next) }
        else if (event.key == Qt.Key_Plus || event.key == Qt.Key_Minus || event.key == Qt.Key_Equal) {
            const next = Layout.step(catalog.find(chosen).sizes, box.w, box.h, event.key != Qt.Key_Minus)
            if (next) save(Layout.resize(layout, chosen, [next], next[0], next[1], columns, most))
        } else if (event.key == Qt.Key_Delete || event.key == Qt.Key_Backspace) remove(chosen)
        else return false
        return true
    }
}
