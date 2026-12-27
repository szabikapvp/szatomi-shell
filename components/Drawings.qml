import QtQuick

import qs.config
import qs.utils

// Small drawings to choose from, for what changes how something looks: a desktop with a bar and a window. The chosen one
// is black around with its name. `options` are { value, text, draw }, where `draw` says what differs: dark, top, corner
Flow {
    id: root

    property var options: []
    property var current
    signal picked(var value)

    spacing: Settings.space3

    Repeater {
        model: root.options

        Pressable {
            id: one
            required property var modelData
            readonly property bool on: modelData.value === root.current
            readonly property var draw: modelData.draw ?? {}
            readonly property var look: Colors.of(draw.dark ?? Settings.dark)
            readonly property real corner: draw.corner ?? Settings.cornerFactor
            readonly property bool above: draw.top ?? Settings.barOnTop
            readonly property int frame: Settings.px(4)

            text: modelData.text
            Accessible.role: Accessible.RadioButton
            Accessible.checked: on
            radius: Settings.radiusLg
            implicitWidth: Settings.px(156)
            implicitHeight: Settings.px(84) + frame + Settings.rowTall - Settings.space2
            onClicked: if (!on) root.picked(modelData.value)

            background: Rectangle {
                radius: one.radius
                color: one.on ? Colors.inverse : one.lit ? Colors.plain.controlHover : Colors.plain.control
                Behavior on color { ColorAnim {} }
            }
            contentItem: Item {
                Rectangle {
                    x: one.frame
                    y: one.frame
                    width: parent.width - one.frame * 2
                    height: Settings.px(84)
                    radius: Settings.inner(one.radius, one.frame, Settings.radiusSm)
                    color: one.look.desktop
                    clip: true
                    Rectangle { id: bar; y: one.above ? 0 : parent.height - height; width: parent.width; height: Settings.px(10); color: one.look.bg; topLeftRadius: one.above ? parent.radius : 0; topRightRadius: topLeftRadius; bottomLeftRadius: one.above ? 0 : parent.radius; bottomRightRadius: bottomLeftRadius }
                    Rectangle {
                        x: one.frame
                        y: (one.above ? bar.height : 0) + one.frame
                        width: parent.width - one.frame * 2
                        height: parent.height - bar.height - one.frame * 2
                        radius: one.draw.corner ? Settings.px(12) * one.corner : Settings.px(3)
                        color: one.look.surface
                    }
                }
                StyledText { x: Settings.space3; y: Settings.px(84) + one.frame + (parent.height - Settings.px(84) - one.frame - height) / 2; kind: "action"; text: one.text; color: one.on ? Colors.textOnInverse : Colors.text }
            }
        }
    }
}
