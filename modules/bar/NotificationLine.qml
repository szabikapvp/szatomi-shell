import QtQuick
import Quickshell
import Quickshell.Widgets

import qs.components
import qs.config
import qs.services
import qs.utils

// A notification in the middle of the bar, in the opposite color. Pointing at it uncovers its button, a click opens the
// time panel, throwing it left or right gets rid of it
Item {
    id: root

    property var entry: null
    // Keeps what it showed while it leaves
    property var shown: null
    property real most: Settings.px(480)
    readonly property var tone: Colors.black
    readonly property bool wide: hover.hovered || Notifications.focused || ["reply", "failed"].includes(shown?.phase)
    readonly property string phase: shown?.phase ?? "message"
    readonly property bool buttoned: wide && (shown?.button ?? null) != null && ["message", "failed"].includes(phase)
    readonly property real want: phase == "reply" ? most : Math.min(most, content.implicitWidth + Settings.space2 + (buttoned ? Settings.space2 + button.width + Settings.px(3) : Settings.padding))

    signal opened()

    visible: size.value > 0.5
    width: size.value
    height: Settings.control
    onEntryChanged: if (entry) { flight.to = 0; flight.jump(); shown = entry }
    Binding { target: Notifications; property: "held"; value: hover.hovered && root.entry != null }

    Spring { id: size; to: root.entry ? root.want : 0; kind: root.entry ? "bounce" : "panelClose" }

    // Thrown away, it flies on with the speed of the hand
    Spring { id: flight; kind: "toss"; onSettled: if (to != 0 && root.entry) Notifications.dismiss(root.entry) }

    HoverHandler { id: hover; cursorShape: root.phase == "reply" ? Qt.ArrowCursor : Qt.PointingHandCursor }
    Dragging { active: drag.active }

    DragHandler {
        id: drag
        target: null
        yAxis.enabled: false
        enabled: root.phase != "reply"
        dragThreshold: Settings.dragDistance
        onTranslationChanged: if (active) { flight.stop(); flight.value = translation.x }
        onActiveChanged: {
            if (active) return
            const speed = centroid.velocity.x
            const end = flight.value + speed * 0.2
            flight.velocity = speed
            flight.to = Math.abs(end) > Settings.px(120) ? Math.sign(end) * Settings.px(600) : 0
            flight.animate()
        }
    }

    TapHandler { onTapped: root.opened(); enabled: root.phase != "reply" }
    TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: if (root.entry) Notifications.dismiss(root.entry) }

    Rectangle {
        x: flight.value
        width: parent.width
        height: parent.height
        radius: Settings.radiusMd
        color: Colors.inverse
        opacity: Math.max(0, 1 - Math.abs(flight.value) / Settings.px(400))
        scale: drag.active ? 0.98 : 1
        clip: true

        Row {
            id: content
            x: Settings.space2
            height: parent.height
            spacing: Settings.space2

            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: Settings.px(18)
                height: width
                readonly property bool symbol: root.phase == "done" || (root.shown?.glyph ?? "") != ""
                Wait { anchors.centerIn: parent; scale: 0.7; running: root.phase == "busy"; color: root.tone.text }
                Icon { anchors.centerIn: parent; visible: parent.symbol && root.phase != "busy"; name: root.phase == "done" ? "checkmark" : root.shown?.glyph ?? ""; filled: true; color: words.color }
                IconImage { anchors.fill: parent; visible: !parent.symbol && root.phase != "busy" && source != ""; source: root.shown?.icon ? Quickshell.iconPath(root.shown.icon, true) : "" }
                Icon { anchors.centerIn: parent; visible: !parent.symbol && root.phase != "busy" && !root.shown?.icon; name: "alert"; filled: true; color: words.color }
            }

            StyledText {
                id: who
                anchors.verticalCenter: parent.verticalCenter
                visible: ["message", "reply"].includes(root.phase) && text != ""
                width: Math.min(implicitWidth, Settings.px(root.shown?.count > 1 ? 340 : 160))
                elide: Text.ElideRight
                kind: "action"
                tone: root.tone
                text: root.shown?.count > 1 ? `${root.shown.count} messages from ${root.shown.from}` : root.shown?.title ?? ""
                color: root.shown?.red ? root.tone.errorText : root.tone.text
            }

            StyledText {
                id: words
                anchors.verticalCenter: parent.verticalCenter
                visible: root.phase != "reply" && text != ""
                width: Math.min(implicitWidth, root.most - x - Settings.padding - (root.buttoned ? button.width : 0))
                elide: Text.ElideRight
                tone: root.tone
                text: root.phase == "message" ? (root.shown?.count > 1 ? "" : root.shown?.body ?? "") : root.shown?.said ?? ""
                color: root.shown?.red || root.phase == "failed" ? root.tone.errorText : root.tone.text
            }
        }

        TextInput {
            id: answer
            visible: root.phase == "reply"
            x: content.x + who.x + who.width + Settings.space2
            width: enter.x - x - Settings.space2
            height: parent.height
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            font: who.font
            renderType: Text.NativeRendering
            color: root.tone.text
            selectionColor: root.tone.selected
            selectedTextColor: root.tone.textOnSelected
            onVisibleChanged: if (visible) { text = root.shown?.draft ?? ""; forceActiveFocus() }
            onTextEdited: root.shown.draft = text
            Keys.onReturnPressed: Notifications.reply(root.entry, text)
            Keys.onEnterPressed: Notifications.reply(root.entry, text)
            Keys.onEscapePressed: root.entry.phase = "message"
            StyledText { visible: answer.text == ""; anchors.verticalCenter: parent.verticalCenter; quiet: true; tone: root.tone; text: root.shown?.source?.inlineReplyPlaceholder || "Write a reply" }
        }

        StyledText { id: enter; visible: answer.visible; anchors.right: parent.right; anchors.rightMargin: Settings.padding; anchors.verticalCenter: parent.verticalCenter; kind: "label"; quiet: true; tone: root.tone; text: "Enter" }

        Button {
            id: button
            anchors.right: parent.right
            anchors.rightMargin: Settings.px(3)
            anchors.verticalCenter: parent.verticalCenter
            visible: root.buttoned
            kind: "main"
            small: true
            focusPolicy: Qt.NoFocus
            tone: root.tone
            text: root.shown?.button?.text ?? ""
            onClicked: Notifications.press(root.entry)
        }
    }

    FocusRing { targetRadius: Settings.radiusMd; tone: Colors.ground; shown: Notifications.focused && root.phase == "message" }
}
