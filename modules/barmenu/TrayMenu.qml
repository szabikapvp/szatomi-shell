import QtQml.Models
import QtQuick
import Quickshell
import Quickshell.Widgets

import qs.components
import qs.config
import qs.services

// The apps in the background: their icons at the top, and below them the one that was chosen with its own menu
MenuPage {
    id: root

    readonly property var apps: Tray.apps
    // By its item, because the list is made anew whenever one of them changes
    property var chosen: null
    readonly property var app: apps.find(app => app.item == chosen) ?? apps.find(app => app.wants) ?? apps[0] ?? null
    // The menus inside its menu that were opened
    property var inside: []
    readonly property var entries: Array.from(openers.objectAt(openers.count - 1)?.children?.values ?? [])
    readonly property var own: inside.length > 0 ? null : entries.find(Tray.quits) ?? null
    // Without what the panel has itself, and without lines that are left over at an end or beside each other
    readonly property var rows: entries.filter(entry => entry != own && !(entry.text == "" && !entry.isSeparator) && !(entry.text == app?.name && !entry.enabled))
        .filter((entry, i, all) => !entry.isSeparator || i > 0 && i < all.length - 1 && !all[i - 1].isSeparator && all.slice(i).some(one => !one.isSeparator))

    readonly property real gap: Settings.space2 + Settings.hairline

    function choose(app) { chosen = app.item; inside = [] }

    wide: Math.round(usual * 248 / 320)
    onAppsChanged: if (apps.length == 0) Panels.close("tray")
    // So a change in the list doesn't move the choice
    Component.onCompleted: chosen = app?.item ?? null

    // A menu is only sent once something holds it open, and it's lost when nothing does. So every level that was opened is
    // held, and all that a click can lead to, or the panel would be empty for a moment and shrink
    component Held: Instantiator {
        id: held
        property var menus: []
        model: ScriptModel { values: held.menus.filter(menu => menu) }
        QsMenuOpener { required property var modelData; menu: modelData }
    }
    Held { id: openers; menus: [root.app?.item.menu ?? null].concat(root.inside) }
    Held { menus: root.apps.map(app => app.item.menu) }
    Held { menus: root.entries.filter(entry => entry.hasChildren) }

    // At most four in a row, which share the width
    Grid {
        id: icons
        visible: root.apps.length > 1
        width: parent.width
        columns: Math.max(1, Math.ceil(root.apps.length / Math.max(1, Math.ceil(root.apps.length / 4))))
        spacing: Settings.space2
        Repeater {
            model: root.apps
            Pressable {
                id: one
                required property var modelData
                readonly property bool on: modelData.item == root.app?.item
                width: Math.floor((icons.width - icons.spacing * (icons.columns - 1)) / icons.columns)
                height: Settings.px(48)
                tip: modelData.name
                onClicked: root.choose(modelData)
                background: Rectangle { radius: one.radius; color: one.on ? Colors.plain.selected : one.lit ? Colors.plain.controlHover : Colors.plain.control }
                contentItem: Item {
                    IconImage { anchors.centerIn: parent; implicitSize: Settings.px(24); source: one.modelData.icon }
                    Mark { visible: one.modelData.wants && !one.on; anchors { right: parent.right; top: parent.top; margins: Settings.px(5) } }
                }
            }
        }
    }

    Row {
        width: parent.width
        spacing: Settings.space3
        Button { id: back; visible: root.inside.length > 0; glyph: "arrow-left"; tip: "Back"; onClicked: root.inside = root.inside.slice(0, -1) }
        IconImage { visible: !back.visible && !icons.visible; anchors.verticalCenter: parent.verticalCenter; implicitSize: Settings.px(24); source: root.app?.icon ?? "" }
        StyledText {
            width: parent.width - x
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            kind: "h3"
            text: root.inside[root.inside.length - 1]?.text ?? root.app?.name ?? ""
        }
    }

    // Eight rows, and half of one more to show that it goes on
    Scroller {
        id: view
        visible: root.rows.length > 0
        x: -Settings.space3
        width: parent.width + Settings.space3 * 2
        height: {
            let high = 0, count = 0
            for (const entry of root.rows) {
                if (!entry.isSeparator && ++count > 8) return high + Settings.row / 2
                high += entry.isSeparator ? root.gap : Settings.row
            }
            return high
        }
        contentHeight: list.height
        Connections { target: root; function onChosenChanged() { view.contentY = 0 } function onInsideChanged() { view.contentY = 0 } }
        Column {
            id: list
            width: parent.width
            Repeater {
                model: root.rows
                Item {
                    id: entry
                    required property var modelData
                    width: parent.width
                    height: modelData.isSeparator ? root.gap : row.height
                    Divider { visible: entry.modelData.isSeparator; x: Settings.space3; width: parent.width - x * 2; anchors.verticalCenter: parent.verticalCenter }
                    ListRow {
                        id: row
                        visible: !entry.modelData.isSeparator
                        width: parent.width
                        enabled: entry.modelData.enabled
                        text: entry.modelData.text
                        onClicked: {
                            if (entry.modelData.hasChildren) { root.inside = root.inside.concat([entry.modelData]); return }
                            entry.modelData.triggered()
                            // A switch stays in view
                            if (entry.modelData.buttonType == QsMenuButtonType.None) Panels.close()
                        }
                        Icon { visible: entry.modelData.checkState == Qt.Checked; anchors.verticalCenter: parent.verticalCenter; name: "checkmark"; color: row.ink }
                        Icon { visible: entry.modelData.hasChildren; anchors.verticalCenter: parent.verticalCenter; name: "chevron-right"; color: row.ink }
                    }
                }
            }
        }
    }

    Row {
        visible: root.app != null && root.inside.length == 0
        width: parent.width
        spacing: Settings.space2
        Button { id: open; focus: true; kind: "main"; width: (parent.width - parent.spacing) / 2; text: "Open"; onClicked: { Tray.open(root.app); Panels.close() } }
        Button { width: open.width; text: "Quit"; enabled: root.own != null || root.app?.about?.pid > 1; onClicked: Tray.quit(root.app, root.own) }
    }
}
