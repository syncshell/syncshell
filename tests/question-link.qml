import QtQuick
import QtQuick.Window
import QtTest
import Quickshell
import "../hosts/omarchy/ui"

// The address in a question opens by mouse and by keys, and a question
// without one keeps its two choices.
ShellRoot {
    id: root

    property int step: 0
    property int opens: 0
    property int cancels: 0

    Window {
        visible: true
        width: 420
        height: 300

        TestCase {
            id: input
            when: false
        }

        SharedDialogConfirm {
            id: question
            anchors.fill: parent
            message: "Install it?\n\nMore about it:"
            link: "https://example.org/program"
            onLinkOpened: root.opens++
            onCanceled: root.cancels++
        }
    }

    function find(item, text) {
        if (item.text === text)
            return item;
        for (var child of item.children) {
            var found = find(child, text);
            if (found)
                return found;
        }
        return null;
    }

    function check(actual, expected, message) {
        if (JSON.stringify(actual) === JSON.stringify(expected))
            return;
        console.error(message + ": " + JSON.stringify(actual));
        Qt.exit(1);
        throw new Error(message);
    }

    function walk(moves) {
        return moves.map(function (dy) {
            question.move(dy);
            return question.selectedIndex;
        });
    }

    Timer {
        interval: 60
        running: true
        repeat: true
        onTriggered: {
            switch (root.step++) {
            case 0:
                question.opened = true;
                break;
            case 1:
                input.mouseClick(root.find(question, question.link));
                break;
            case 2:
                root.check([root.opens, root.cancels], [1, 0], "a click on the address opens it, the question stays");
                question.move(-1);
                root.check([question.linkSelected, question.confirming], [true, false], "Return belongs to the address");
                question.selectedIndex = 0;
                root.check(root.walk([0, -1, -1, 0, 0]), [1, 2, 2, 0, 1], "up to the address and back, sideways between the buttons");
                question.link = "";
                question.selectedIndex = 0;
                root.check(root.walk([-1, 1, 0]), [1, 0, 1], "two choices without an address");
                console.log("question link tests passed");
                Qt.quit();
            }
        }
    }
}
