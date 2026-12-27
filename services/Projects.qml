pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import qs.config

// Folders with git in them inside the projects folder: { name, path }, the last changed first
Singleton {
    id: root

    property var list: []

    function look() { if (Settings.projectFolder != "" && !finder.running) finder.running = true }
    Component.onCompleted: look()

    Process {
        id: finder
        command: ["find", Settings.projectFolder, "-maxdepth", "3", "-name", ".git", "-not", "-path", "*/node_modules/*", "-printf", "%T@ %h\n"]
        stdout: StdioCollector {
            onStreamFinished: root.list = text.trim().split("\n").filter(line => line != "").sort((a, b) => parseFloat(b) - parseFloat(a))
                .map(line => line.slice(line.indexOf(" ") + 1)).map(path => ({ name: path.split("/").pop(), path: path }))
        }
    }
}
