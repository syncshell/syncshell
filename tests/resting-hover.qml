import QtQuick
import QtQuick.Window
import QtTest
import Quickshell
import "../hosts/omarchy/ui"

// After a question closes, the button under the resting pointer must not take
// the keyboard cursor from the button that asked it.
ShellRoot {
    id: root

    property int step: 0
    property bool asked: false
    property string cursor: ""
    property bool direct: Quickshell.env("SYNCSHELL_TEST_DIRECT") === "1"

    function hovered(name) {
        if (direct)
            cursor = name;
        else
            choice.offer(() => root.cursor = name);
    }

    Window {
        id: window
        visible: true
        width: 420
        height: 300

        TestCase {
            id: input
            when: false
        }

        Item {
            anchors.fill: parent

            SharedWidgetHoverChoice {
                id: choice
            }

            Row {
                spacing: 20
                SharedWidgetTooltipButton {
                    width: 60
                    height: 40
                    text: "folders"
                    onHovered: function (on) {
                        if (on)
                            root.hovered("folders");
                    }
                }
                SharedWidgetTooltipButton {
                    width: 60
                    height: 40
                    text: "x"
                    onHovered: function (on) {
                        if (on)
                            root.hovered("x");
                    }
                    onClicked: root.asked = true
                }
            }

            SharedDialogConfirm {
                anchors.fill: parent
                opened: root.asked
                message: "Remove?"
                onOpenedChanged: choice.rest()
            }
        }
    }

    function check(expected, when) {
        if (cursor === expected)
            return;
        console.error(when + ": the cursor is on \"" + cursor + "\", not on \"" + expected + "\"");
        Qt.exit(1);
        throw new Error(when);
    }

    function move(x, y) {
        input.mouseMove(window.contentItem, x, y);
    }

    Timer {
        interval: 60
        running: true
        repeat: true
        onTriggered: {
            switch (root.step++) {
            case 2:
                root.move(200, 100);
                break;
            case 3:
                root.move(110, 30);
                break;
            case 4:
                root.move(108, 22);
                break;
            case 5:
                root.check("x", "a moving pointer selects");
                input.mouseClick(window.contentItem, 108, 22);
                break;
            case 7:
                root.move(60, 22);
                break;
            case 8:
                root.move(30, 20);
                break;
            case 9:
                root.check("x", "nothing behind a question is selected");
                root.asked = false;
                break;
            case 13:
                root.check("x", "a resting pointer after the question");
                root.move(33, 21);
                break;
            case 14:
                root.move(36, 22);
                break;
            case 15:
                root.check("folders", "the pointer moves again");
                // The keyboard went on; moving inside the button leaves it.
                root.cursor = "x";
                root.move(40, 24);
                break;
            case 16:
                root.check("x", "the keyboard keeps its choice");
                console.log("resting hover tests passed");
                Qt.quit();
            }
        }
    }
}
