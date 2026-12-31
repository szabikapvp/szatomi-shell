pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// Another program wants to see the screen. The portal starts scripts/share-picker, which waits for the answer here
Singleton {
    id: root

    // { pipe, windows: [{ id, name, title, address }], workspaces: [{ id, name }] }. An older portal can't share workspaces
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
    // id[HN>]length:name[HM>]its displays[HE>], one after the other
    function readWorkspaces(list) {
        return list.split("[HE>]").filter(part => part.includes("[HN>]")).map(part => {
            const [id, rest] = part.split("[HN>]")
            return { id: id, name: rest.split("[HM>]")[0].replace(/^\d+:/, "") }
        })
    }
    // The r lets the program show the same again without asking
    function answer(choice, once) {
        if (!request) return
        const said = choice == "" ? "" : `[SELECTION]${once ? "" : "r"}/${choice}`
        Quickshell.execDetached(["sh", "-c", "printf '%s\\n' \"$2\" > \"$1\"", "sh", request.pipe, said])
        request = null
    }

    IpcHandler {
        target: "share"
        function ask(pipe: string, windows: string, workspaces: string): void {
            root.answer("", true)
            root.request = { pipe: pipe, windows: root.read(windows), workspaces: root.readWorkspaces(workspaces) }
        }
    }
}
