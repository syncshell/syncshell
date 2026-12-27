import QtQuick
import QtQuick.Window
import QtTest
import Quickshell
import "../hosts/omarchy/ui"

// While a question is open nothing behind it reacts to the mouse. A click
// beside it means "Cancel", or nothing where a question needs an answer.
ShellRoot {
    id: root

    property int step: 0
    property int shown: -1
    property int hovers: 0
    property int hits: 0
    property int cancels: 0

    readonly property var cases: [
        { name: "question", cancels: 1 },
        { name: "forced choice", cancels: 0 },
        { name: "removal question", cancels: 1 }
    ]

    Window {
        id: window
        visible: true
        width: 420
        height: 300

        TestCase {
            id: input
            when: false
        }

        SharedWidgetTooltipButton {
            id: behind
            width: 60
            height: 40
            text: "behind"
            onHovered: function (hovered) {
                if (hovered)
                    root.hovers++;
            }
            onClicked: root.hits++
        }

        Flickable {
            id: list
            y: 240
            width: parent.width
            height: 60
            contentHeight: 400
        }

        SharedDialogConfirm {
            anchors.fill: parent
            opened: root.shown === 0
            message: "Remove peer-laptop from this device?"
            onCanceled: root.cancels++
        }

        SharedDialogChoice {
            anchors.fill: parent
            opened: root.shown === 1
            message: "Which port?"
            choices: ["Auto-port", "Manual port", "Cancel"]
            onActionRequested: root.cancels++
        }

        SettingsSelfRemovalDialog {
            anchors.fill: parent
            opened: root.shown === 2
            onCanceled: root.cancels++
        }
    }

    function check(condition, message) {
        if (condition)
            return;
        console.error(message);
        Qt.exit(1);
        throw new Error(message);
    }

    Timer {
        interval: 60
        running: true
        repeat: true
        onTriggered: {
            var round = Math.floor(root.step / 20);
            var part = root.step++ % 20;
            if (part === 0) {
                root.shown = -1;
                input.mouseMove(window.contentItem, 200, 200);
            } else if (part === 1) {
                root.hovers = root.hits = root.cancels = 0;
                if (round < root.cases.length)
                    root.shown = round;
            } else if (part === 3 || part === 4)
                input.mouseMove(window.contentItem, 4 + part, 10);
            else if (part === 5) {
                // Without a question the same movement and click arrive.
                root.check((root.hovers > 0) === (round === root.cases.length), "round " + round + ": the button behind saw the mouse " + root.hovers + " times");
                input.mouseWheel(window.contentItem, 8, 270, 0, -120);
            } else if (part === 7)
                root.check((list.contentY > 0) === (round === root.cases.length), "round " + round + ": the list behind scrolled to " + list.contentY);
            else if (part === 14)
                input.mouseClick(window.contentItem, 8, 10);
            else if (part === 16) {
                if (round === root.cases.length) {
                    root.check(root.hits === 1, "the button works without a question");
                    console.log("question backdrop tests passed");
                    Qt.quit();
                    return;
                }
                root.check(root.hits === 0, root.cases[round].name + ": the click went through");
                root.check(root.cancels === root.cases[round].cancels, root.cases[round].name + ": a click beside it canceled " + root.cancels + " times");
            }
        }
    }
}
