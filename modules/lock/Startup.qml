import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

import qs.components
import qs.config
import qs.services
import qs.utils

// The logo and a row of squares that fills up while the desktop gets ready, once after logging in. Then the desktop
// appears square by square from the middle
Scope {
    id: root

    // What has to be there first, and how it's called when it takes long
    property bool wallpaper: false
    readonly property var steps: [
        { text: "Loading the wallpaper", done: wallpaper },
        { text: "Looking for displays", done: Displays.current.length > 0 },
        { text: "Looking for programs", done: DesktopEntries.applications.values.length > 0 }
    ]
    readonly property var missing: steps.find(step => !step.done)
    readonly property real ready: steps.filter(step => step.done).length / steps.length
    // The squares that are on. They follow what's done one by one, so the row is seen filling
    property int filled: 0
    property bool late: false
    property bool leaving: false
    property bool over: started.text() != "" || !Settings.startupPicture
    onOverChanged: if (over) started.setText("yes")
    Component.onCompleted: if (over) started.setText("yes")

    // Empty in a new session. A shell that is only started again doesn't show it
    FileView { id: started; path: Settings.runtime + "/started"; blockLoading: true; printErrors: false }

    Timer {
        running: !root.over && !root.leaving
        repeat: true
        interval: 28
        onTriggered: {
            if (root.filled < Math.round(root.ready * 16)) root.filled++
            if (root.filled < 16) return
            root.leaving = true
            Sounds.play("startup")
        }
    }
    Timer { running: !root.over; interval: 2000; onTriggered: root.late = true }
    // Whatever is still missing by now comes later
    Timer { running: !root.over; interval: 10000; onTriggered: root.leaving = true }

    Variants {
        model: root.over ? [] : Quickshell.screens
        PanelWindow {
            id: window
            required property var modelData
            screen: modelData
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            anchors { left: true; right: true; top: true; bottom: true }
            WlrLayershell.namespace: "quickshell"
            WlrLayershell.layer: WlrLayer.Overlay
            mask: Region { width: root.leaving ? 0 : window.width; height: root.leaving ? 0 : window.height }

            Squares {
                anchors.fill: parent
                shown: !root.leaving
                onSettled: if (!shown) root.over = true

                Rectangle { anchors.fill: parent; color: Colors.bg }
                Column {
                    anchors.centerIn: parent
                    spacing: Settings.px(48)
                    Logo { id: logo; anchors.horizontalCenter: parent.horizontalCenter; size: Settings.px(55) }
                    DotRow { anchors.horizontalCenter: parent.horizontalCenter; count: 16; value: root.filled / 16 }
                }
                StyledText { anchors.horizontalCenter: parent.horizontalCenter; y: Math.round(parent.height / 2) + Settings.px(110); visible: root.late && !root.leaving && root.missing; quiet: true; text: root.missing?.text ?? "" }
            }
        }
    }
}
