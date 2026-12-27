pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Quick notes, the newest first. Each is { id, text, time }. Saved while you write
Singleton {
    id: root

    readonly property var list: saved.notes
    readonly property string newest: list[0]?.text ?? ""

    FileView {
        id: file
        path: Quickshell.statePath("notes.json")
        blockLoading: true
        printErrors: false
        onAdapterUpdated: Qt.callLater(file.writeAdapter)
        adapter: JsonAdapter { id: saved; property var notes: [] }
    }
    Component.onCompleted: file.text()

    function add(text) {
        const note = { id: Date.now().toString(36), text: text, time: Date.now() }
        saved.notes = [note].concat(Array.from(saved.notes))
        return note.id
    }
    function edit(id, text) { saved.notes = Array.from(saved.notes).map(note => note.id == id ? { id: id, text: text, time: Date.now() } : note) }
    // Gives back what was deleted and where it was, for Undo
    function remove(id) {
        const at = Array.from(saved.notes).findIndex(note => note.id == id)
        const note = saved.notes[at]
        saved.notes = Array.from(saved.notes).filter(note => note.id != id)
        return { note: note, at: at }
    }
    function restore(removed) {
        const notes = Array.from(saved.notes)
        notes.splice(removed.at, 0, removed.note)
        saved.notes = notes
    }
}
