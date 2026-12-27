import QtQuick

import qs.components
import qs.config
import qs.services

// How many of your servers answer. There's no page behind it
Box {
    id: root
    acts: false
    contentItem: Item {
        StyledText {
            x: Settings.space3
            y: root.h > 1 ? Settings.space3 : (parent.height - height - word.height) / 2
            kind: "h2"
            text: !Servers.asked ? "–" : `${Servers.upCount} of ${Servers.list.length}`
        }
        // A square for each, red for one that is down
        Row {
            visible: root.lengthy
            x: root.aside
            anchors.verticalCenter: parent.verticalCenter
            spacing: Settings.dot(4)
            Repeater { model: root.lengthy ? Servers.list : []; Rectangle { required property var modelData; width: Settings.dot(8); height: width; color: Servers.down.some(one => one.name == modelData.name) ? Colors.error : Colors.text } }
        }
        StyledText {
            id: word
            x: Settings.space3
            y: root.h > 1 ? parent.height - height - Settings.space3 : (parent.height + parent.height - height * 2) / 2 - Settings.space3
            width: parent.width - Settings.space3 * 2
            elide: Text.ElideRight
            quiet: true
            text: Servers.down.length == 1 ? Servers.down[0].name + " is down" : Servers.down.length > 1 ? Servers.down.length + " are down" : Servers.list.length == 1 ? Servers.list[0].name : "Your servers"
            color: Servers.down.length > 0 ? Colors.plain.errorText : Colors.muted
        }
    }
}
