import QtQuick
import Quickshell
import Quickshell.Widgets

import qs.components
import qs.config
import qs.services

// One notification in the time panel, with its whole text and all its buttons. Throwing it left or right clears it
Item {
    id: root

    required property var entry
    property bool answering: false
    readonly property var buttons: (entry.canReply ? [{ text: "Reply", run: () => root.answering = true }] : [])
        .concat(entry.source?.actions.some(action => action.identifier == "default") ? [{ text: "Open", run: () => { Notifications.press(entry); Panels.close() } }] : [])
        .concat(entry.source ? entry.actions : (entry.button ? [entry.button] : []).concat(entry.actions))

    implicitHeight: body.height

    DragHandler {
        id: drag
        target: null
        yAxis.enabled: false
        dragThreshold: Settings.dragDistance
        onActiveChanged: if (!active && Math.abs(translation.x + centroid.velocity.x * 0.2) > Settings.px(120)) Notifications.dismiss(root.entry)
    }
    TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: Notifications.dismiss(root.entry) }
    HoverHandler { id: hover; cursorShape: Qt.OpenHandCursor }
    Dragging { active: drag.active }

    Row {
        id: body
        x: drag.active ? drag.translation.x : 0
        width: parent.width
        spacing: Settings.space3

        Item {
            width: Settings.px(32)
            height: width
            Image { id: picture; anchors.fill: parent; visible: status == Image.Ready; source: root.entry.image; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(64, 64) }
            IconImage { id: icon; anchors.centerIn: parent; implicitSize: Settings.px(24); visible: !picture.visible && source != ""; source: root.entry.icon ? Quickshell.iconPath(root.entry.icon, true) : "" }
            Icon { anchors.centerIn: parent; visible: !picture.visible && !icon.visible && root.entry.glyph != ""; name: root.entry.glyph; size: Settings.iconSizeAlone }
            Person { anchors.fill: parent; visible: !picture.visible && !icon.visible && root.entry.glyph == ""; name: root.entry.title || root.entry.app }
        }

        Column {
            width: parent.width - Settings.px(32) - Settings.space3
            spacing: Settings.space2
            Column {
                width: parent.width
                Item {
                    width: parent.width
                    // As high as the button that appears, or a list would cut it off
                    height: Math.max(title.height, Settings.controlSmall)
                    StyledText { id: title; anchors.verticalCenter: parent.verticalCenter; width: parent.width - when.width - Settings.space2; elide: Text.ElideRight; kind: "action"; text: root.entry.title || root.entry.app; color: root.entry.red ? Colors.plain.errorText : Colors.text }
                    StyledText { id: when; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; visible: !hover.hovered; kind: "label"; quiet: true; text: Clock.ago(root.entry.time) }
                    Button { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; visible: hover.hovered; small: true; kind: "quiet"; glyph: "dismiss"; tip: "Clear"; onClicked: Notifications.dismiss(root.entry) }
                }
                StyledText { visible: text != ""; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 8; elide: Text.ElideRight; text: root.entry.body }
            }
            Flow {
                visible: root.buttons.length > 0 && !root.answering
                width: parent.width
                spacing: Settings.space2
                Repeater {
                    model: root.buttons
                    Button { required property var modelData; text: modelData.text; still: root.buttons.length > 1; onClicked: modelData.run() }
                }
            }
            Field {
                visible: root.answering
                width: parent.width
                hint: "Write a reply"
                text: root.entry.draft
                onVisibleChanged: if (visible) forceActiveFocus()
                onEdited: root.entry.draft = text
                onAccepted: { root.entry.source?.sendInlineReply(text); Notifications.dismiss(root.entry) }
                Keys.onEscapePressed: root.answering = false
            }
        }
    }
}
