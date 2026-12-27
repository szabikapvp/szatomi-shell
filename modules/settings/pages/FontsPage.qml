import QtQuick

import qs.components
import qs.config
import qs.services

Page {
    id: root
    property int most: 30
    property string typed: ""
    readonly property var shown: FontFiles.installed.filter(font => font.family.toLowerCase().includes(typed.toLowerCase())).sort((a, b) => b.own - a.own || a.family.localeCompare(b.family))
    Component.onCompleted: { FontFiles.refresh(); FontFiles.look() }

    function styles(count) { return count == 1 ? "1 style" : count + " styles" }

    // Downloaded ones come first, and can be tried before they're installed
    Rectangle {
        visible: FontFiles.found.length > 0
        width: parent.width
        height: news.height + Settings.space4 * 2
        radius: Settings.radiusBox
        color: Colors.black.fill
        Column {
            id: news
            x: Settings.space4
            y: Settings.space4
            width: parent.width - Settings.space4 * 2
            spacing: Settings.space3
            Item {
                width: parent.width
                height: Math.max(words.height, get.height)
                Column {
                    id: words
                    width: parent.width - get.width - Settings.space3
                    StyledText { width: parent.width; elide: Text.ElideRight; kind: "h3"; tone: Colors.black; text: FontFiles.found.length == 1 ? "1 new font in Downloads" : FontFiles.found.length + " new fonts in Downloads" }
                    StyledText { width: parent.width; elide: Text.ElideRight; quiet: true; tone: Colors.black; text: FontFiles.found.map(font => font.family).join(", ") }
                }
                Button { id: get; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; kind: "main"; tone: Colors.black; enabled: !FontFiles.installing; text: "Install"; onClicked: FontFiles.install(FontFiles.found) }
            }
            Repeater {
                model: FontFiles.found.slice(0, 3)
                TextInput {
                    required property var modelData
                    FontLoader { id: loaded; source: "file://" + modelData.files[0] }
                    width: news.width
                    clip: true
                    text: modelData.family + ", the quick brown fox"
                    color: Colors.black.text
                    selectionColor: Colors.black.selected
                    selectedTextColor: Colors.black.textOnSelected
                    renderType: Text.NativeRendering
                    font.family: loaded.name
                    font.pixelSize: Settings.kinds.h2.font.pixelSize * Settings.textFactor
                }
            }
        }
    }

    Group {
        title: "Installed"
        Field { visible: FontFiles.installed.length > Settings.searchFrom; width: parent.width; glyph: "search"; hint: `Search ${FontFiles.installed.length} fonts`; onEdited: { root.typed = text.trim(); root.most = 30 } }
        Item { visible: !FontFiles.looked; width: 1; height: looks.height + Settings.space3; Wait { id: looks; y: Settings.space3; running: !FontFiles.looked } }
        Repeater {
            model: root.shown.slice(0, root.most)
            Item {
                id: row
                required property var modelData
                required property int index
                readonly property string used: modelData.family == "Geist" ? ", used by the shell" : modelData.family == "Geist Mono" ? ", used in the terminal" : ""
                width: parent.width
                // Without room beside the name, what is known about it goes below
                readonly property bool under: name.implicitWidth + about.implicitWidth + end.width + Settings.space3 * 2 > width
                height: Settings.px(40) * Settings.textScale / 100 + (under ? about.height : 0)
                Divider { visible: row.index > 0; width: parent.width }
                StyledText { id: name; y: (parent.height - height - (row.under ? about.height : 0)) / 2; width: parent.width - end.width - Settings.space3 - (row.under ? 0 : about.implicitWidth + Settings.space3); elide: Text.ElideRight; font.family: row.modelData.family; font.variableAxes: ({}); font.pixelSize: Math.round(20 * Settings.textFactor); lineHeightMode: Text.ProportionalHeight; lineHeight: 1; text: row.modelData.family }
                StyledText { id: about; x: row.under ? 0 : parent.width - end.width - (end.width > 0 ? Settings.space2 : 0) - width; y: row.under ? name.y + name.height : (parent.height - height) / 2; quiet: true; text: root.styles(row.modelData.styles.length) + row.used }
                Item {
                    id: end
                    readonly property bool there: row.modelData.own && row.used == ""
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: there ? remove.width : 0
                    height: remove.height
                    Button { id: remove; visible: end.there; glyph: "delete"; tip: "Remove"; onClicked: FontFiles.remove(row.modelData) }
                }
            }
        }
        Button { visible: root.shown.length > root.most; text: "Show more"; onClicked: root.most += 60 }
        StyledText { visible: FontFiles.looked && root.shown.length == 0; quiet: true; text: "Nothing found." }
    }
}
