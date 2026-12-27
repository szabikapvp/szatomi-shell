import QtQuick
import Quickshell
import qs.services
ShellRoot { Timer { interval: 1500; running: true; onTriggered: Sounds.play("notification") } Component.onCompleted: console.log(Look.rules) }
