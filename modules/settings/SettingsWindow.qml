import QtQuick
import QtQuick.Templates as T
import Quickshell
import Quickshell.Hyprland

import qs.components
import qs.config
import qs.services
import qs.utils
import "pages"

// The settings: a normal window that tiles with the others. The pages are at the left, typing searches all of them
FloatingWindow {
    id: root

    property string page: "theme"
    property string subject: ""
    property string search: ""
    readonly property bool narrow: width < Settings.px(680)
    // Pages with more than their settings. The rest are made from the settings list
    readonly property var own: ({
        wallpaper: "WallpaperPage", fonts: "FontsPage", displays: "DisplaysPage", controlcenter: "ControlCenterPage", launcher: "LauncherPage",
        notifications: "NotificationsPage", network: "NetworkPage", bluetooth: "BluetoothPage", audio: "SoundPage", input: "InputPage", power: "PowerPage",
        storage: "StoragePage", defaults: "DefaultsPage", autostart: "AutostartPage", datetime: "TimePage", updates: "UpdatesPage", about: "AboutPage"
    })

    signal finished()

    title: "Settings"
    color: Colors.bg
    // It tiles, but someone can let it float
    implicitWidth: Math.min(Settings.px(1000), Math.round((screen?.width ?? 1920) * 0.9))
    implicitHeight: Math.min(Settings.px(720), Math.round((screen?.height ?? 1080) * 0.85))
    minimumSize: Qt.size(Settings.px(360), Settings.px(320))
    onVisibleChanged: if (!visible) finished()

    function show(name) {
        const known = Settings.schema.pages.some(one => one.id == name)
        if (known) page = name
        search = ""
        field.text = ""
        home.forceActiveFocus()
        Hyprland.dispatch(`hl.dsp.focus({ window = "title:^Settings$" })`)
    }
    function step(by) {
        const pages = Settings.schema.pages
        const at = pages.findIndex(one => one.id == page)
        page = pages[Math.max(0, Math.min(pages.length - 1, at + by))].id
        search = ""
    }

    FocusScope {
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            if (Shortcuts.recording != "") { Shortcuts.press(event); event.accepted = true; return }
            if (event.key == Qt.Key_Escape && root.search != "") { field.text = ""; home.forceActiveFocus() }
            else if (event.key == Qt.Key_F && event.modifiers & Qt.ControlModifier) field.forceActiveFocus()
            // Letters typed anywhere but in a field start the search
            else if (/^[a-z]$/i.test(event.text) && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) { field.forceActiveFocus(); field.input.insert(field.text.length, event.text) }
            else return
            event.accepted = true
        }
        Keys.onReleased: event => { if (Shortcuts.recording != "") { Shortcuts.release(event); event.accepted = true } }

        // THE PAGES

        Scroller {
            id: side
            tone: Colors.ground
            width: root.narrow ? Settings.row + Settings.space3 * 2 : Settings.px(240) + Settings.space3 * 2
            height: parent.height
            contentHeight: names.height + Settings.space3 * 2

            FocusScope {
                id: list
                focus: true
                x: Settings.space3
                y: Settings.space3
                width: side.width - Settings.space3 * 2
                height: names.height
                Keys.onDownPressed: root.step(1)
                Keys.onUpPressed: root.step(-1)

                // Has the keyboard when the search doesn't
                T.Control { id: home; focus: true; focusPolicy: Qt.TabFocus }

                Column {
                    id: names
                    width: parent.width

                    Field {
                        id: field
                        visible: !root.narrow || activeFocus || text != ""
                        width: root.narrow ? Settings.px(200) : parent.width
                        z: 1
                        glyph: "search"
                        hint: "Search"
                        tone: Colors.ground
                        onTextChanged: root.search = text.trim().toLowerCase()
                    }
                    Item { width: 1; height: Settings.space3 }

                    Repeater {
                        model: Settings.schema.pages
                        Item {
                            id: row
                            required property var modelData
                            required property int index
                            readonly property bool gap: index > 0 && (modelData.part ?? 0) != (Settings.schema.pages[index - 1].part ?? 0)
                            width: names.width
                            height: Settings.row + (gap ? Settings.space4 : 0)
                            ListRow {
                                id: line
                                y: parent.height - height
                                width: parent.width
                                tone: Colors.ground
                                focusPolicy: Qt.NoFocus
                                leftPadding: root.narrow ? 0 : Settings.padding
                                rightPadding: leftPadding
                                glyph: row.modelData.icon
                                text: root.narrow ? "" : row.modelData.name
                                tip: root.narrow ? row.modelData.name : ""
                                Accessible.name: row.modelData.name
                                on: root.search == "" && root.page == row.modelData.id
                                onClicked: { root.page = row.modelData.id; root.subject = ""; field.text = ""; home.forceActiveFocus() }
                                Mark { visible: row.modelData.id == "updates" && Updates.count > 0; anchors.verticalCenter: parent.verticalCenter }
                            }
                            // The keyboard is on the whole list, the ring on the page it is at
                            Item { anchors.fill: line; FocusRing { targetRadius: Settings.radiusRow; tone: Colors.ground; shown: home.visualFocus && row.current } }
                            onYChanged: reveal()
                            readonly property bool current: root.page == modelData.id
                            onCurrentChanged: reveal()
                            // With a new height, from the top: the search stays in view while there is room for it
                            Connections { target: side; function onHeightChanged() { if (root.page == modelData.id) { side.contentY = 0; reveal() } } }
                            function reveal() {
                                if (!current || side.height <= 0) return
                                const top = y + Settings.space3
                                if (top < side.contentY) side.contentY = Math.max(0, top - Settings.space3)
                                else if (top + height > side.contentY + side.height) side.contentY = Math.min(side.furthest, top + height + Settings.space3 - side.height)
                            }
                        }
                    }
                }
            }
        }

        // THE PAGE

        Scroller {
            id: view
            // A little earlier than the page, so the keyboard ring of a button at its edge isn't cut
            readonly property int room: Settings.focusRing * 2
            tone: Colors.ground
            x: side.width - room
            width: parent.width - x
            height: parent.height
            contentHeight: body.height + Settings.space3 * 2

            Column {
                id: body
                x: view.room
                y: Settings.space3
                width: view.width - x - Settings.space3
                spacing: Settings.space3

                StyledText {
                    visible: root.search == ""
                    width: parent.width
                    leftPadding: Settings.space4
                    elide: Text.ElideRight
                    kind: "h2"
                    tone: Colors.ground
                    text: Settings.schema.pages.find(one => one.id == root.page)?.name ?? ""
                }

                Loader {
                    id: loader
                    visible: root.search == ""
                    active: root.search == ""
                    width: parent.width
                    source: "pages/" + (root.own[root.page] ?? "StockPage") + ".qml"
                    onLoaded: {
                        item.width = Qt.binding(() => loader.width)
                        if (!root.own[root.page]) item.subject = Qt.binding(() => root.page)
                        view.contentY = 0
                    }
                }

                // What was found: pages by their name, and the settings themselves
                Group {
                    id: found
                    readonly property var pages: root.search == "" ? [] : Settings.schema.pages.filter(one => [one.name].concat(one.words).join(" ").toLowerCase().includes(root.search))
                    visible: pages.length > 0
                    title: "Pages"
                    Repeater {
                        model: found.pages
                        ListRow { required property var modelData; x: -Settings.space3; width: parent.width + Settings.space3 * 2; glyph: modelData.icon; text: modelData.name; onClicked: { root.page = modelData.id; field.text = "" } }
                    }
                }
                Groups { id: hits; visible: root.search != ""; search: root.search == "" ? " none " : root.search }
                StyledText { visible: root.search != "" && found.pages.length == 0 && hits.groups.length == 0; leftPadding: Settings.space4; quiet: true; tone: Colors.ground; text: "Nothing found." }
            }
        }

        // The side buttons of the mouse can be shortcuts too
        MouseArea {
            anchors.fill: parent
            enabled: Shortcuts.recording != ""
            acceptedButtons: Qt.AllButtons & ~(Qt.LeftButton | Qt.RightButton | Qt.MiddleButton)
            onPressed: mouse => Shortcuts.pressButton(mouse)
        }

        // Font files dropped anywhere on the window
        DropArea {
            anchors.fill: parent
            onDropped: drop => {
                const files = drop.urls.map(url => decodeURIComponent(url.toString().replace(/^file:\/\//, ""))).filter(path => /\.(ttf|otf|zip)$/i.test(path))
                if (files.length == 0) return
                FontFiles.look(files)
                root.page = "fonts"
                drop.accept()
            }
        }
    }
}
