import QtQuick

import qs.components
import qs.config
import qs.services

// The boxes of a page, made from the settings list: one for each group, in the order they're listed
Column {
    id: root

    property string page: ""
    // Only these groups, or all of them
    property var only: null
    // What was typed into the search, over all pages
    property string search: ""
    spacing: Settings.space3
    width: parent?.width ?? 0

    readonly property var entries: Settings.schema.entries.filter(entry => !entry.hidden && (!entry.laptop || Battery.available) && (!entry.touchpad || Keyboard.touchpad)
        && (search != "" ? [entry.label, entry.description ?? "", entry.group].join(" ").toLowerCase().includes(search) : entry.page == page && (!only || only.includes(entry.group))))
    readonly property var groups: {
        const found = []
        for (const entry of entries) {
            const title = search != "" ? Settings.schema.pages.find(page => page.id == entry.page).name : entry.group
            const group = found.find(one => one.title == title) ?? found[found.push({ title: title, entries: [] }) - 1]
            group.entries.push(entry)
        }
        return found
    }

    Repeater {
        model: root.groups
        Group {
            id: group
            required property var modelData
            title: modelData.title
            Repeater {
                model: group.modelData.entries
                Setting { required property var modelData; required property int index; entry: modelData; line: index > 0 }
            }
        }
    }
}
