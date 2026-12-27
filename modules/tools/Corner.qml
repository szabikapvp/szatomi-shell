import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.components
import qs.config
import qs.services
import qs.utils

// The screenshot that was just taken waits here for 6 seconds: a click opens it to draw on, it can be dragged into a
// window, or thrown to the right. What was read from a text or a code is in the same place
PanelWindow {
    id: root

    readonly property var item: Capture.waiting
    readonly property bool written: item?.text !== undefined
    readonly property bool wanted: item != null && !gone
    property bool gone: false
    // The last one stays while it leaves
    property var shown: null
    onItemChanged: if (item) { shown = item; gone = false; push.jump(); push.to = 0; push.jump(); clock.restart() }

    signal opened(string file)

    screen: Quickshell.screens.find(screen => screen.name == shown?.display) ?? null
    visible: (wanted || rise.value > 0) && Capture.kind == ""
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    anchors { right: true; bottom: !Settings.barOnTop; top: Settings.barOnTop }
    implicitWidth: box.width + Settings.space3 * 2
    implicitHeight: box.height + Settings.space3 * 2
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    mask: Region { item: box }

    function leave() { gone = true; clock.stop() }

    Timer { id: clock; interval: 6000; onTriggered: if (hover.hovered || drag.active) restart(); else root.leave() }
    Spring { id: rise; to: root.wanted ? 1 : 0; epsilon: 0.005; kind: root.wanted ? "panel" : "panelClose"; onSettled: if (!root.wanted) Capture.waiting = null }
    Spring { id: push; to: 0; kind: "toss"; onSettled: if (to > 0) root.leave() }

    Rectangle {
        id: box
        x: Settings.space3 + (root.width - Settings.space3) * (1 - rise.value) + push.value
        y: Settings.space3
        width: root.written ? Settings.wide(320) : shot.width + Settings.ring * 2
        height: root.written ? words.height + Settings.space3 * 2 : shot.height + Settings.ring * 2
        radius: root.written ? Settings.radiusLg : Settings.radiusMd + Settings.ring
        color: root.written ? Colors.surface : Colors.bg

        HoverHandler { id: hover }

        Image {
            id: shot
            readonly property real fit: Math.min(Settings.px(240) / Math.max(1, implicitWidth), Settings.px(160) / Math.max(1, implicitHeight), 1)
            visible: !root.written
            anchors.centerIn: parent
            width: Math.max(Settings.px(48), implicitWidth * fit)
            height: Math.max(Settings.px(32), implicitHeight * fit)
            fillMode: Image.PreserveAspectFit
            source: root.shown?.file ? "file://" + root.shown.file : ""
            asynchronous: false

            Drag.dragType: Drag.Automatic
            Drag.supportedActions: Qt.CopyAction
            Drag.mimeData: ({ "text/uri-list": "file://" + encodeURI(root.shown?.file ?? "") + "\r\n" })
            Drag.imageSource: source
            Drag.imageSourceSize: Qt.size(width, height)
            Drag.hotSpot: Qt.point(width / 2, height / 2)
            Drag.onDragFinished: action => { Drag.active = false; if (action != Qt.IgnoreAction) root.leave() }

            HoverHandler { cursorShape: Qt.PointingHandCursor }
            Dragging { active: drag.active }
            TapHandler { onTapped: { Capture.draw(root.shown.file); root.leave() } }
            // To the right it follows the hand and can be thrown away. Any other way it is dragged into a window
            DragHandler {
                id: drag
                property bool pushing: false
                // Of the hand, not of the picture, which moves along
                readonly property point way: Qt.point(centroid.scenePosition.x - centroid.scenePressPosition.x, centroid.scenePosition.y - centroid.scenePressPosition.y)
                target: null
                onActiveChanged: {
                    if (active) {
                        pushing = way.x > Math.abs(way.y)
                        if (!pushing) shot.Drag.active = true
                    } else if (pushing) {
                        const away = centroid.velocity.x > 300 || push.value > box.width / 2
                        push.velocity = centroid.velocity.x
                        push.to = away ? root.width : 0
                        push.animate()
                        pushing = false
                    }
                }
                onWayChanged: if (active && pushing) { push.stop(); push.value = Math.max(0, way.x) }
            }
            Accessible.role: Accessible.Button
            Accessible.name: "Draw on the screenshot"
        }

        Column {
            id: words
            visible: root.written
            x: Settings.space4
            y: Settings.space3
            width: parent.width - Settings.space4 * 2
            spacing: Settings.space1
            StyledText { kind: "h3"; text: root.shown?.title ?? "" }
            StyledText { visible: text != ""; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 6; elide: Text.ElideRight; quiet: true; text: root.shown?.text ?? "" }
            Button { visible: /^https?:\/\/\S+$/.test(root.shown?.text ?? ""); text: "Open link"; onClicked: { Quickshell.execDetached(["xdg-open", root.shown.text]); root.leave() } }
        }
    }
}
