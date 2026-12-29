import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

import qs.components
import qs.config
import qs.services
import qs.utils
import "../settings/pages"

// The control center with the launcher in it: a cream panel of boxes in one of six places, where you last put it. You
// hold it on the cream to drag or throw it. Typing goes into its field right away
PanelWindow {
    id: root

    required property var modelData
    // The bar of this display, if it has one: the panel grows out of its red square
    property var bar: null
    readonly property string display: modelData.name
    readonly property bool open: Panels.isOpen("control", display)
    readonly property int away: Settings.panelGap
    readonly property bool besideBar: bar != null && !Fullscreen.coversBar(modelData)
    readonly property int barred: besideBar ? Settings.barGap + Settings.bar : 0
    readonly property rect room: Qt.rect(away, Settings.barOnTop ? barred + away : away, width - away * 2, height - barred - away * 2)

    // "board", "page" or "answer". Results show whenever something is typed
    property string view: "board"
    property string page: ""
    property string subject: ""
    readonly property bool searching: view == "board" && Launcher.words != ""
    property var asking: null

    screen: modelData
    visible: grow.showing
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region {
        x: grow.held ? 0 : grow.goal.x
        y: grow.held ? 0 : grow.goal.y
        width: !root.open ? 0 : grow.held ? root.width : grow.goal.width
        height: !root.open ? 0 : grow.held ? root.height : grow.goal.height
    }

    HyprlandFocusGrab {
        id: grab
        active: root.open && !pause.running
        windows: root.bar ? [root, root.bar] : [root]
        // A click outside first ends rearranging, the next one closes
        onCleared: root.left()
    }
    Connections { target: Panels; function onOutside() { root.left() } }
    function left() {
        if (!open) return
        if (board.arranging) { board.arranging = false; pause.restart() }
        else Panels.close("control")
    }
    Timer { id: pause; interval: 50 }

    onOpenChanged: {
        if (open) {
            Launcher.prepare()
            view = "board"
            asking = null
            field.text = ""
            suggestions.marked = 0
            field.forceActiveFocus()
        } else {
            board.arranging = false
            Assistant.stop()
        }
    }

    // The assistant is told what keeps the computer busy, so that's measured from the first letter
    readonly property bool curious: open && Settings.assistant && searching
    onCuriousChanged: Disk.watchers += curious ? 1 : -1

    // ITS PLACE

    FileView {
        id: file
        path: Quickshell.statePath("board.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        printErrors: false
        onAdapterUpdated: Qt.callLater(file.writeAdapter)
        adapter: JsonAdapter {
            id: store
            // -1, 0 or 1 across, "bar" or "far" up and down, so a bar that moves to the top takes it along
            property int across: -1
            property string side: "bar"
            property var boxes: null
        }
    }
    Component.onCompleted: file.text()
    // A list from the file isn't quite an array yet
    readonly property var boxes: store.boxes ? Array.from(store.boxes) : null

    readonly property bool lower: (store.side == "bar") != Settings.barOnTop
    // Next to the red square it comes out of the square, elsewhere out of its own corner or the middle of its edge
    readonly property bool besideButton: besideBar && store.across == -1 && store.side == "bar"

    function spot(across, low, wide, high) {
        return Qt.point(across < 0 ? room.x : across > 0 ? room.x + room.width - wide : Math.round(room.x + (room.width - wide) / 2), low ? room.y + room.height - high : room.y)
    }
    function put(across, low) {
        store.across = across
        store.side = low != Settings.barOnTop ? "bar" : "far"
    }
    // The nearest of the six places to where it would end up
    function land(x, y) {
        const wide = grow.goal.width, high = grow.goal.height
        let best = null, least = Infinity
        for (const across of [-1, 0, 1]) for (const low of [false, true]) {
            const at = spot(across, low, wide, high)
            const far = Math.hypot(at.x - x, at.y - y)
            if (far < least) { least = far; best = [across, low] }
        }
        put(best[0], best[1])
    }
    function step(dx, dy) {
        if (dx) store.across = Math.max(-1, Math.min(1, store.across + dx))
        if (dy) put(store.across, dy > 0)
        grow.landing = "panel"
    }
    // Past the edge it follows less and less
    function rubber(at, low, high, size) {
        const over = at < low ? low - at : at > high ? at - high : 0
        const give = over * size * 0.55 / (size + 0.55 * over)
        return at < low ? low - give : at > high ? high + give : at
    }

    Connections {
        target: Panels
        enabled: root.open
        function onMove(dx, dy) { root.step(dx, dy) }
        function onRearrange() { root.view = "board"; field.text = ""; board.arranging = true; board.chosen = board.order[0]?.type ?? ""; board.byKeys = true }
    }

    // KEYS

    function openPage(name, about) {
        if (pages[name]) { page = name; subject = about ?? ""; view = "page"; pageView.forceActiveFocus() }
        else { Panels.settings(name); Panels.close("control") }
    }
    readonly property var pages: ({
        network: "../settings/pages/NetworkPage.qml", bluetooth: "../settings/pages/BluetoothPage.qml",
        audio: "../settings/pages/AudioPage.qml", load: "../settings/pages/LoadPage.qml"
    })

    function back() {
        if (view == "answer") { Assistant.forget(); view = "board" }
        else if (view == "page") view = "board"
        else if (asking) { asking = null; return }
        else if (field.text != "") field.text = ""
        else { Panels.close("control"); return }
        field.forceActiveFocus()
    }

    readonly property var rows: view == "answer" ? (Assistant.suggestion ? [{ name: Assistant.suggestion.text, glyph: Assistant.suggestion.glyph, kind: "Suggestion", actions: [{ text: Assistant.suggestion.verb, keys: ["Enter"], run: Assistant.suggestion.run }] }] : []) : searching ? Launcher.results : Launcher.suggestions
    readonly property var list: searching || view == "answer" ? found : suggestions

    function act(result, which) {
        const action = result?.actions[which]
        if (!action) return
        if (result.sure && asking != result) { asking = result; return }
        asking = null
        if (action.asks) { view = "answer"; field.text = "" }
        action.run()
        if (!action.stays) Panels.close("control")
    }

    // Enter came before the first result did
    property bool hurried: false
    onSearchingChanged: hurried = false
    Connections {
        target: Launcher
        function onQueryChanged() { root.hurried = false }
        function onResultsChanged() { if (root.hurried) Qt.callLater(() => { if (root.hurried) { root.hurried = false; root.act(Launcher.results[0], 0) } }) }
    }

    function pressed(event) {
        const ctrl = event.modifiers & Qt.ControlModifier
        const chosen = list.results[list.marked]
        const which = keys => chosen?.actions.findIndex(action => action.keys.join(" ") == keys) ?? -1
        if (board.key(event)) { event.accepted = true; return }
        // On a box the arrows walk the board, up from the top row goes back to the field, and letters are typed there
        if (view == "board" && board.current() != "") {
            const way = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[event.key]
            if (way) { if (!board.go(way[0], way[1]) && way[1] < 0) field.forceActiveFocus(); event.accepted = true; return }
            if (event.text >= " " && !ctrl && event.key != Qt.Key_Delete) {
                field.forceActiveFocus()
                field.insert(field.length, event.text)
                event.accepted = true
                return
            }
        }
        if (event.key == Qt.Key_Escape) board.arranging ? board.arranging = false : back()
        else if (event.key == Qt.Key_Return || event.key == Qt.Key_Enter) {
            if (view == "answer" && field.text.trim() != "") { const text = field.text; field.text = ""; Assistant.ask(text) }
            else if (ctrl && !(searching && Launcher.old)) act(chosen, which("Ctrl Enter"))
            else if (searching && Launcher.old) hurried = true
            else if (searching || view == "answer" || suggestions.visible) act(chosen, 0)
        }
        else if (event.key == Qt.Key_Down) {
            if ((searching || view == "answer" || suggestions.visible) && list.marked < list.results.length - 1) list.move(1)
            else if (!searching && view == "board") board.enter()
        }
        else if (event.key == Qt.Key_Up) list.move(-1)
        else if (event.key == Qt.Key_Tab && !searching && view == "board") board.enter()
        else if (ctrl && event.key == Qt.Key_C && field.selectedText == "") {
            if (view == "answer") { Launcher.copy(Assistant.answer); return }
            if (which("Ctrl C") >= 0) act(chosen, which("Ctrl C")); else return
        }
        else return
        event.accepted = true
    }

    // THE PANEL

    Grow {
        id: grow
        anchors.fill: parent
        open: root.open
        color: Colors.bg
        radius: Settings.radiusBoard
        fromRadius: root.besideButton ? Settings.radiusBarButton : 0
        from: {
            if (root.besideButton) {
                const button = root.bar.rectOf("control"), inset = (button.width - Settings.px(20)) / 2
                return Qt.rect(button.x + inset, button.y + (button.height - Settings.px(20)) / 2, Settings.px(20), Settings.px(20))
            }
            return Qt.rect(store.across < 0 ? goal.x : store.across > 0 ? goal.x + goal.width : goal.x + goal.width / 2, root.lower ? goal.y + goal.height : goal.y, 1, 1)
        }

        readonly property int wide: board.implicitWidth + Settings.space3 * 2
        readonly property int high: Math.min(root.room.height, body.height + Settings.space3 * 2)
        goal: { const at = root.spot(store.across, root.lower, wide, high); return Qt.rect(at.x, at.y, wide, high) }

        box.scale: held ? 0.98 : 1

        FocusScope {
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => root.pressed(event)

            // Held on the cream between the boxes
            MouseArea {
                id: hand
                anchors.fill: parent
                enabled: !board.arranging
                cursorShape: enabled ? Qt.OpenHandCursor : Qt.ArrowCursor
                property point start
                property point origin
                property var trail: []
                onPressed: mouse => { const at = mapToItem(grow, mouse.x, mouse.y); start = at; origin = grow.at; trail = [{ x: at.x, y: at.y, time: Date.now() }] }
                onPositionChanged: mouse => {
                    const at = mapToItem(grow, mouse.x, mouse.y)
                    if (!grow.held && Math.hypot(at.x - start.x, at.y - start.y) < Settings.dragDistance) return
                    const now = Date.now()
                    trail = trail.filter(one => now - one.time <= 80).concat([{ x: at.x, y: at.y, time: now }])
                    const room = root.room, goal = grow.goal
                    grow.carry(root.rubber(origin.x + at.x - start.x, room.x, room.x + room.width - goal.width, goal.width),
                        root.rubber(origin.y + at.y - start.y, room.y, room.y + room.height - goal.height, goal.height))
                }
                onReleased: finish()
                onCanceled: finish()
                function finish() {
                    if (!grow.held) { field.forceActiveFocus(); return }
                    const now = Date.now()
                    const last = trail.filter(one => now - one.time <= 80)
                    const first = last[0], end = last[last.length - 1]
                    const time = last.length > 1 ? Math.max(8, now - first.time) / 1000 : 1
                    const vx = last.length > 1 ? (end.x - first.x) / time : 0, vy = last.length > 1 ? (end.y - first.y) / time : 0
                    root.land(grow.at.x + vx * 0.2, grow.at.y + vy * 0.2)
                    grow.release(vx, vy, Math.hypot(vx, vy) > Settings.px(50))
                }
            }

            // Two fingers sideways go back
            WheelHandler {
                acceptedDevices: PointerDevice.TouchPad
                orientation: Qt.Horizontal
                enabled: root.view == "page"
                property real far: 0
                onActiveChanged: far = 0
                onWheel: event => { far += event.angleDelta.x / 8; if (far > Settings.px(80)) { far = -Infinity; root.back() } }
            }

            Scroller {
                id: scroller
                anchors.fill: parent
                anchors.margins: Settings.space3
                contentHeight: body.height
                tone: Colors.ground
                clip: contentHeight > height

                // A board taller than the screen slides while a box is held near its edge
                Timer {
                    interval: 16
                    repeat: true
                    running: board.lifted != "" && scroller.contentHeight > scroller.height
                    onTriggered: {
                        const y = board.mapToItem(scroller, 0, board.last.y).y, edge = Settings.px(48)
                        const by = y < edge ? y - edge : y > scroller.height - edge ? y - scroller.height + edge : 0
                        const to = Math.max(0, Math.min(scroller.contentHeight - scroller.height, scroller.contentY + by / 4))
                        const moved = to - scroller.contentY
                        if (moved == 0) return
                        scroller.contentY = to
                        board.slid(moved)
                    }
                }

                Column {
                    id: body
                    width: parent.width
                    spacing: Settings.space3

                    // The field, or the head of a page
                    Rectangle {
                        id: search
                        visible: root.view != "page"
                        width: parent.width
                        height: Math.max(Settings.rowTall, field.implicitHeight + Settings.space3 * 2)
                        radius: Settings.radiusBox
                        color: Colors.surface

                        Icon { id: glass; x: Settings.px(14); anchors.verticalCenter: parent.verticalCenter; name: "search" }
                        TextInput {
                            id: field
                            anchors.left: glass.right
                            anchors.leftMargin: Settings.space2
                            anchors.right: parent.right
                            anchors.rightMargin: Settings.space4
                            anchors.verticalCenter: parent.verticalCenter
                            clip: true
                            focus: true
                            font: hint.font
                            renderType: Text.NativeRendering
                            color: Colors.text
                            selectionColor: Colors.inverse
                            selectedTextColor: Colors.textOnInverse
                            Accessible.name: hint.text
                            onTextChanged: { root.asking = null; found.marked = 0; if (root.view == "board") Launcher.query = text }
                            StyledText { id: hint; opacity: field.text == "" ? 1 : 0; quiet: true; text: root.view == "answer" ? "Ask more" : "Search or ask" }
                        }
                        MouseArea { anchors.fill: parent; z: -1; cursorShape: Qt.IBeamCursor; onClicked: field.forceActiveFocus() }
                    }

                    // The button of a page is 24 from the corner of the panel: 32 less 24 is the 8 it is round
                    Item {
                        visible: root.view == "page"
                        width: parent.width
                        height: head.y + head.height
                        Row {
                            id: head
                            x: Settings.space3
                            y: Settings.space3
                            spacing: Settings.space2
                            Button { id: arrow; tone: Colors.ground; glyph: "arrow-left"; tip: "Back"; onClicked: root.back() }
                            StyledText { anchors.verticalCenter: parent.verticalCenter; kind: "h3"; tone: Colors.ground; text: root.page == "load" ? "Processor and memory" : Settings.schema.pages.find(page => page.id == root.page)?.name ?? "" }
                        }
                    }

                    Results {
                        id: suggestions
                        visible: root.view == "board" && !root.searching && suggestions.results.length > 0 && !board.arranging
                        width: parent.width
                        active: field.activeFocus
                        results: Launcher.suggestions
                        onPicked: index => root.act(suggestions.results[index], 0)
                    }

                    Answer { visible: root.view == "answer"; width: parent.width }

                    // While something is typed it's as high as a full list, so the field stays where it is from letter to letter.
                    // Keys that need a second line take it from the list
                    Results {
                        id: found
                        visible: root.searching || (root.view == "answer" && found.results.length > 0)
                        width: parent.width
                        results: root.searching || root.view == "answer" ? root.rows : []
                        readonly property real spare: root.room.height - Settings.space3 * 2 - search.height - body.spacing * 2 - keys.line
                        fixed: root.searching ? Math.max(Settings.row, Math.min(Settings.row * 7.5, spare) - Math.max(0, keys.implicitHeight - keys.line)) : 0
                        onPicked: index => { if (!(root.searching && Launcher.old)) root.act(found.results[index], 0) }

                        StyledText { visible: root.searching && Launcher.nothing; x: glass.x; height: Settings.row; verticalAlignment: Text.AlignVCenter; quiet: true; tone: Colors.ground; text: "Nothing found." }
                    }

                    KeyLine {
                        id: keys
                        visible: root.searching || (root.view == "answer" && actions.length > 0)
                        height: Math.max(line, implicitHeight)
                        width: parent.width
                        leftPadding: glass.x
                        actions: root.asking ? [{ text: root.asking.sure, keys: ["Enter"] }, { text: "No", keys: ["Esc"] }]
                            : (found.chosen?.actions ?? []).concat(root.view == "answer" && Assistant.answer != "" ? [{ text: "Copy answer", keys: ["Ctrl", "C"] }] : [])
                    }

                    Board {
                        id: board
                        visible: root.view == "board" && !root.searching
                        saved: root.boxes
                        onChanged: layout => store.boxes = layout
                        onPageRequested: page => root.openPage(page)
                        onDone: Panels.close("control")
                    }

                    FocusScope {
                        id: pageView
                        visible: root.view == "page"
                        width: parent.width
                        height: visible ? pageLoader.height : 0
                        Loader {
                            id: pageLoader
                            width: parent.width
                            focus: true
                            active: root.view == "page"
                            source: root.pages[root.page] ?? ""
                            onLoaded: { item.width = Qt.binding(() => pageLoader.width); arrow.forceActiveFocus() }
                        }
                    }
                }
            }
        }
    }
}
