import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets

import qs.components
import qs.config
import qs.services
import qs.utils

// Every window: the workspaces as a strip along the top, the windows of the current one below, as large as they fit.
// A window can be dragged to another workspace, and typing looks through all of them
PanelWindow {
    id: root

    property int shown: Spaces.current
    property string search: ""
    property int at: 0
    // The one that is dragged
    property var held: null
    property point pointer
    property int over: 0

    readonly property var numbers: {
        const last = Math.max(Spaces.current, ...Spaces.used.map(workspace => workspace.id))
        // One more, so a window can go to a new one
        return Array.from({ length: Math.min(10, last + 1) }, (_, i) => i + 1)
    }
    readonly property var places: search == "" ? Spaces.windowsOf(shown).sort((a, b) => a.y - b.y || a.x - b.x)
        : [].concat(...Spaces.used.map(workspace => Spaces.windowsOf(workspace.id))).filter(place => (place.window.title + " " + Spaces.nameOf(place.window)).toLowerCase().includes(search.toLowerCase()))
    onPlacesChanged: at = Math.max(0, Math.min(at, places.length - 1))

    signal finished()

    Component.onCompleted: Spaces.refresh()

    screen: Quickshell.screens.find(screen => screen.name == Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    color: Colors.bg
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    // The rows that make the windows the largest: every count of rows is tried
    readonly property var layout: {
        const gap = Settings.space5, name = Settings.space2 + Settings.px(20) + Settings.space3
        const w = field.width, h = field.height
        let best = { height: 0, spots: [] }
        for (let rows = 1; rows <= places.length; rows++) {
            const per = Math.ceil(places.length / rows)
            const lines = []
            for (let i = 0; i < places.length; i += per) lines.push(places.slice(i, i + per))
            let high = (h - gap * (lines.length - 1)) / lines.length - name
            for (const line of lines) high = Math.min(high, (w - gap * (line.length - 1)) / line.reduce((sum, place) => sum + place.w / place.h, 0))
            // Never larger than they are
            high = Math.min(high, ...places.map(place => place.h))
            if (high <= best.height) continue
            const all = lines.length * (high + name) + gap * (lines.length - 1)
            const spots = []
            lines.forEach((line, row) => {
                const wide = line.reduce((sum, place) => sum + place.w / place.h * high, 0) + gap * (line.length - 1)
                let x = (w - wide) / 2
                for (const place of line) { const own = place.w / place.h * high; spots.push({ x: Math.round(x), y: Math.round((h - all) / 2 + row * (high + name + gap)), w: Math.round(own), h: Math.round(high), row: row }); x += own + gap }
            })
            best = { height: high, spots: spots }
        }
        return best.spots
    }

    function open(place) { if (place) Spaces.focus(place.window); finished() }
    function go(id) { Spaces.go(id); finished() }
    function step(dx, dy) {
        const here = layout[at]
        if (!here) return
        if (dx != 0) { at = Math.max(0, Math.min(places.length - 1, at + dx)); return }
        const middle = here.x + here.w / 2
        let next = -1
        layout.forEach((spot, i) => { if (spot.row == here.row + dy && (next < 0 || Math.abs(spot.x + spot.w / 2 - middle) < Math.abs(layout[next].x + layout[next].w / 2 - middle))) next = i })
        if (next >= 0) at = next
    }

    FocusScope {
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            if (event.key == Qt.Key_Escape) { if (finder.text != "") finder.text = ""; else root.finished() }
            else if (event.key == Qt.Key_Return || event.key == Qt.Key_Enter) { if (root.places.length > 0) root.open(root.places[root.at]); else root.go(root.shown) }
            else if (event.key == Qt.Key_Left) root.step(-1, 0)
            else if (event.key == Qt.Key_Right) root.step(1, 0)
            else if (event.key == Qt.Key_Up) root.step(0, -1)
            else if (event.key == Qt.Key_Down) root.step(0, 1)
            else if (event.key == Qt.Key_Tab || event.key == Qt.Key_Backtab) { const count = root.numbers.length; root.shown = (root.shown - 1 + (event.key == Qt.Key_Tab ? 1 : count - 1)) % count + 1; root.at = 0 }
            else return
            event.accepted = true
        }

        MouseArea { anchors.fill: parent; onClicked: root.finished() }

        // THE WORKSPACES

        Row {
            id: strip
            y: Settings.space6
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Settings.space4
            readonly property int each: Math.min(Settings.px(160), (parent.width - Settings.space6 * 2 + spacing) / root.numbers.length - spacing)
            Repeater {
                id: small
                model: root.numbers
                Column {
                    id: one
                    required property int modelData
                    // The numbers stay in one line when the displays have different shapes
                    anchors.bottom: parent?.bottom
                    spacing: Settings.space2
                    Rectangle {
                        width: shot.width
                        height: shot.height
                        radius: Settings.radiusMd
                        color: "transparent"
                        WorkspacePicture { id: shot; width: Math.min(strip.each, Math.round(strip.each * 0.625 * screenWidth / screenHeight)); workspace: one.modelData; without: root.held?.window ?? null }
                        Rectangle { anchors.fill: parent; anchors.margins: -Settings.space1; radius: parent.radius + Settings.space1; color: "transparent"; border.width: root.over == one.modelData ? Settings.focusRing : 0; border.color: Colors.text }
                    }
                    Rectangle {
                        readonly property bool on: root.search == "" && root.shown == one.modelData
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.max(height, number.width + Settings.space2 * 2)
                        height: Settings.tag
                        radius: Settings.radiusSm
                        color: on ? Colors.inverse : "transparent"
                        StyledText { id: number; anchors.centerIn: parent; kind: "label"; color: parent.on ? Colors.textOnInverse : Colors.muted; text: one.modelData }
                    }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: { finder.text = ""; if (root.shown == one.modelData) root.go(one.modelData); else { root.shown = one.modelData; root.at = 0 } } }
                }
            }
        }

        // Only there once something was typed
        Field {
            id: finder
            focus: true
            anchors.horizontalCenter: parent.horizontalCenter
            y: strip.y + strip.height + Settings.space4
            width: Settings.wide(320)
            opacity: text != "" ? 1 : 0
            tone: Colors.ground
            glyph: "search"
            onTextChanged: { root.search = text.trim(); root.at = 0 }
        }

        // THE WINDOWS

        Item {
            id: field
            x: Settings.space6
            y: finder.y + finder.height + Settings.space4
            width: parent.width - x * 2
            height: parent.height - y - Settings.space6

            Repeater {
                model: root.places
                Item {
                    id: window
                    required property var modelData
                    required property int index
                    readonly property var spot: root.layout[index] ?? { x: 0, y: 0, w: 0, h: 0 }
                    readonly property bool on: index == root.at
                    readonly property bool held: root.held?.window == modelData.window
                    x: spot.x
                    y: spot.y
                    width: spot.w
                    height: spot.h
                    opacity: held ? 0 : 1
                    Accessible.role: Accessible.Button
                    Accessible.name: Spaces.nameOf(modelData.window) + ", " + modelData.window.title

                    Rectangle { visible: window.on; anchors.fill: parent; anchors.margins: -Settings.space1; radius: Settings.radiusSm + Settings.space1; color: "transparent"; border.width: Settings.focusRing; border.color: Colors.text }
                    ClippingRectangle {
                        anchors.fill: parent
                        radius: Settings.radiusSm
                        color: Colors.surface
                        ScreencopyView { id: copy; anchors.fill: parent; captureSource: window.modelData.window.wayland; live: true }
                        // Some windows can't be shown, at least not at once
                        IconImage { visible: !copy.hasContent; anchors.centerIn: parent; implicitSize: Settings.px(48); source: Spaces.iconOf(window.modelData.window) }
                    }
                    Row {
                        y: parent.height + Settings.space2
                        spacing: Settings.space2
                        IconImage { anchors.verticalCenter: parent.verticalCenter; implicitSize: Settings.px(20); source: Spaces.iconOf(window.modelData.window) }
                        StyledText { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, window.width - Settings.px(28)); elide: Text.ElideRight; tone: Colors.ground; text: Spaces.nameOf(window.modelData.window) }
                    }

                    MouseArea {
                        property point start
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onEntered: if (!root.held) root.at = window.index
                        onPressed: mouse => start = Qt.point(mouse.x, mouse.y)
                        onPositionChanged: mouse => {
                            if (!pressed) return
                            if (!root.held && Math.hypot(mouse.x - start.x, mouse.y - start.y) > Settings.dragDistance) root.held = window.modelData
                            if (!root.held) return
                            root.pointer = mapToItem(null, mouse.x, mouse.y)
                            const at = mapToItem(strip, mouse.x, mouse.y)
                            const child = strip.childAt(at.x, at.y)
                            root.over = child?.modelData ?? 0
                        }
                        onReleased: mouse => {
                            if (root.held) {
                                if (root.over > 0 && root.over != root.held.window.workspace?.id) Spaces.send(root.held.window, root.over)
                                root.held = null
                                root.over = 0
                            } else if (mouse.button == Qt.MiddleButton) Spaces.close(window.modelData.window)
                            else root.open(window.modelData)
                        }
                        onCanceled: { root.held = null; root.over = 0 }
                    }
                }
            }
            StyledText { visible: root.places.length == 0; anchors.centerIn: parent; quiet: true; tone: Colors.ground; text: root.search != "" ? "Nothing found." : "No windows here." }
        }

        Dragging { active: root.held != null }
        // Follows the hand, small enough to see where it goes
        ScreencopyView {
            visible: root.held != null
            width: Settings.px(160)
            height: root.held ? width * root.held.h / root.held.w : 0
            x: root.pointer.x - width / 2
            y: root.pointer.y - height / 2
            captureSource: root.held?.window.wayland ?? null
            live: true
        }
    }
}
