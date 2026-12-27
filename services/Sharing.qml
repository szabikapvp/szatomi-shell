pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// Another program wants to see the screen. The portal starts scripts/share-picker, which waits for the answer here
Singleton {
    id: root

    // { pipe, windows: [{ id, name, title, address }], remembers }
    property var request: null
    // The portal has a stream for as long as somebody watches
    readonly property bool active: Pipewire.nodes.values.some(node => node.name.startsWith("xdph-streaming"))

    // id[HC>]class[HT>]title[HE>]address[HA>], one after the other
    function read(list) {
        return list.split("[HA>]").filter(part => part.includes("[HC>]")).map(part => {
            const [id, rest] = part.split("[HC>]"), [name, last] = rest.split("[HT>]"), [title, address] = last.split("[HE>]")
            return { id: id, name: name, title: title, address: address ?? "" }
        })
    }
    function answer(choice, once) {
        if (!request) return
        const said = choice == "" ? "" : `[SELECTION]${once || !request.remembers ? "" : "r"}/${choice}`
        Quickshell.execDetached(["sh", "-c", "printf '%s\\n' \"$2\" > \"$1\"", "sh", request.pipe, said])
        request = null
    }

    IpcHandler {
        target: "share"
        function ask(pipe: string, windows: string, remembers: bool): void {
            root.answer("", true)
            root.request = { pipe: pipe, windows: root.read(windows), remembers: remembers }
        }
    }
}
