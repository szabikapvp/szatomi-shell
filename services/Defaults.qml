pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Which program opens what. The first type of a kind is the one that is asked, all of them are set
Singleton {
    id: root

    readonly property var kinds: [
        { id: "browser", name: "Browser", types: ["x-scheme-handler/http", "x-scheme-handler/https", "text/html"] },
        { id: "mail", name: "Mail", types: ["x-scheme-handler/mailto"] },
        { id: "folder", name: "Folders", types: ["inode/directory"] },
        { id: "text", name: "Text", types: ["text/plain", "text/markdown"] },
        { id: "picture", name: "Pictures", types: ["image/png", "image/jpeg", "image/webp", "image/gif", "image/avif"] },
        { id: "video", name: "Videos", types: ["video/mp4", "video/x-matroska", "video/webm", "video/quicktime"] },
        { id: "sound", name: "Sound files", types: ["audio/mpeg", "audio/flac", "audio/ogg", "audio/x-wav"] },
        { id: "pdf", name: "PDF", types: ["application/pdf"] },
        { id: "archive", name: "Archives", types: ["application/zip", "application/x-tar", "application/x-7z-compressed"] }
    ]
    // By kind: the desktop entry that is set, and every one that says it can
    property var current: ({})
    property var able: ({})

    function refresh() { reader.running = true }
    function nameOf(id) { return DesktopEntries.applications.values.find(entry => entry.id == id)?.name ?? DesktopEntries.byId(id)?.name ?? id }

    function set(kind, id) {
        const next = Object.assign({}, current)
        next[kind.id] = id
        current = next
        setter.exec(["xdg-mime", "default", id + ".desktop"].concat(kind.types))
    }

    Process { id: setter; onExited: root.refresh() }
    Process {
        id: reader
        command: ["sh", "-c", `
            for type; do echo "is $type $(xdg-mime query default "$type")"; done
            IFS=:; for folder in \${XDG_DATA_HOME:-$HOME/.local/share} \${XDG_DATA_DIRS:-/usr/local/share:/usr/share}; do
                grep -H '^MimeType=' "$folder"/applications/*.desktop 2>/dev/null | sed 's/^.*applications\\///; s/\\.desktop:MimeType=/ /; s/^/can /'
            done`, "sh"].concat(kinds.map(kind => kind.types[0]))
        stdout: StdioCollector {
            onStreamFinished: {
                const current = {}, able = {}
                for (const line of text.split("\n")) {
                    const [word, first, second] = line.split(" ")
                    for (const kind of root.kinds) {
                        if (word == "is" && first == kind.types[0]) current[kind.id] = (second ?? "").replace(/\.desktop$/, "")
                        if (word == "can" && (second ?? "").split(";").includes(kind.types[0])) able[kind.id] = [...new Set((able[kind.id] ?? []).concat([first]))]
                    }
                }
                root.current = current
                root.able = able
            }
        }
    }
}
