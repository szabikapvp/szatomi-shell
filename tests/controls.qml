import QtQuick
import QtTest
import Quickshell
import qs.components
import qs.config

// Drives the shared controls with real clicks and keys. Link it into the shell folder and run it with qs -p, it says PASS or FAIL for each
ShellRoot {
    FloatingWindow {
        id: window
        implicitWidth: 500; implicitHeight: 500; color: Colors.bg

        property var log: []
        Column {
            spacing: 10; padding: 10
            Button { id: button; text: "Copy"; onClicked: { window.log.push("button"); say("Copied") } }
            Button { id: off; text: "Off"; enabled: false; onClicked: window.log.push("off") }
            Switch { id: toggle; onToggle: on = !on }
            Options { id: options; current: 1; options: [0, 1, 2].map(v => ({ value: v, text: "Option " + v })); onPicked: v => current = v }
            Ruler { id: ruler; width: 240; value: 50; normal: 50; onMoved: v => value = v }
            NumberField { id: number; value: 100; to: 9999; onMoved: v => value = v }
            Field { id: field; onAccepted: window.log.push("field " + text) }
            Block { id: block; width: 200; value: 0.5; onMoved: v => value = v }
            HoldButton { id: hold; text: "Hold to delete"; onConfirmed: window.log.push("held") }
            Dropdown { id: drop; current: "c"; options: "abcdefghij".split("").map(v => ({ value: v, text: "Item " + v })); onPicked: v => current = v }
        }

        TestCase {
            id: tests
            when: false
            function check(name, got, want) { console.log(JSON.stringify(got) === JSON.stringify(want) ? "PASS" : "FAIL", name, JSON.stringify(got), "wanted", JSON.stringify(want)) }
            function has(entry) { return window.log.includes(entry) }

            function run() {
                mouseClick(button); check("button clicks", has("button"), true)
                check("button says it worked", button.said, "Copied")
                window.log = []
                mousePress(button); check("pressed gets smaller", button.down, true); mouseMove(button, 300, 300); mouseRelease(button, 300, 300)
                check("moving away cancels", has("button"), false)
                mouseClick(off); check("off doesn't react", has("off"), false)
                mouseClick(toggle); check("switch", toggle.on, true); check("no ring after a click", toggle.visualFocus, false)
                keyClick(Qt.Key_Tab); keyClick(Qt.Key_Backtab, Qt.ShiftModifier); check("ring with the keyboard", toggle.visualFocus, true)
                keyClick(Qt.Key_Space); check("space", toggle.on, false)
                keyClick(Qt.Key_Return); check("enter", toggle.on, true)
                keyClick(Qt.Key_Tab); check("tab goes to options", options.activeFocus, true)
                keyClick(Qt.Key_Right); check("arrow picks", options.current, 2); keyClick(Qt.Key_Right); check("stops at the end", options.current, 2)
                keyClick(Qt.Key_Tab); keyClick(Qt.Key_Right); check("ruler arrow", ruler.value, 51); keyClick(Qt.Key_PageDown); check("ruler page", ruler.value, 41)
                mouseWheel(ruler, 50, 10, 0, 120); check("ruler wheel", ruler.value, 46)
                mouseDoubleClickSequence(ruler, 5, 10); check("double click sets back", ruler.value, 50)
                check("calculates", [number.calculate("1920/2"), number.calculate("2*(3+4)-1"), number.calculate("-5+1,5"), isNaN(number.calculate("alert(1)"))], [960, 13, -3.5, true])
                mouseClick(number); check("types", number.typing, true); for (const c of "1920/2") keyClick(c); keyClick(Qt.Key_Return); check("number typed", [number.value, number.typing], [960, false])
                wait(600); mousePress(number, 20, 10); mouseMove(number, 28, 10, 20, Qt.LeftButton); mouseMove(number, 36, 10, 20, Qt.LeftButton); mouseRelease(number, 36, 10); check("number dragged 4 steps", number.value, 964)
                mouseClick(field); for (const c of "hey") keyClick(c); keyClick(Qt.Key_Return); check("field", has("field hey"), true)
                mousePress(block, 100, 10); mouseMove(block, 120, 10, 20, Qt.LeftButton); mouseMove(block, 140, 10, 20, Qt.LeftButton); mouseRelease(block, 140, 10); check("block follows the hand", block.value, 0.7)
                mousePress(hold); wait(300); mouseRelease(hold); wait(400); check("short hold does nothing", [has("held"), hold.filled], [false, 0])
                mousePress(hold); wait(1000); mouseRelease(hold); check("full hold", has("held"), true)
                wait(400); window.log = []; hold.forceActiveFocus(Qt.TabFocusReason); keyPress(Qt.Key_Return); wait(1000); keyRelease(Qt.Key_Return); check("hold with enter", window.log, ["held"])
                drop.typed = "ite"; drop.typed = "m e"; check("dropdown filters", drop.shown.map(o => o.value), ["e"]); drop.pick(0); check("dropdown picks", drop.current, "e")
                console.log("DONE")
            }
        }
        Timer { interval: 1500; running: true; onTriggered: tests.run() }
    }
}
