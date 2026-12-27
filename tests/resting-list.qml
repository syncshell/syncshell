import QtQuick
import QtQuick.Window
import QtTest
import Quickshell
import "../hosts/omarchy/ui"

// A list opened by keyboard under a resting pointer keeps its own row, so
// Return takes what was chosen and not what the pointer happens to cover.
ShellRoot {
    id: root

    property int step: 0
    readonly property var names: ["a", "b", "c", "d"]

    Window {
        id: window
        visible: true
        width: 420
        height: 420

        TestCase {
            id: input
            when: false
        }

        SharedWidgetDropdown {
            id: single
            x: 20
            y: 20
            width: 360
            height: 40
            showLabel: false
            value: "a"
            options: root.names.map(name => ({
                        value: name,
                        label: "folder " + name
                    }))
            onChanged: function (value) {
                single.value = value;
            }
        }

        SharedWidgetMultiSelect {
            id: multiple
            visible: root.step > 20
            x: 20
            y: 20
            width: 360
            values: []
            options: root.names.map(name => ({
                        value: name,
                        label: "device " + name,
                        description: "text"
                    }))
            onChanged: function (values) {
                multiple.values = values;
            }
        }
    }

    function check(actual, expected, message) {
        if (JSON.stringify(actual) === JSON.stringify(expected))
            return;
        console.error(message + ": " + JSON.stringify(actual));
        Qt.exit(1);
        throw new Error(message);
    }

    // The rows of the open list that are lit.
    function lit() {
        var found = [];
        function visit(item) {
            if (item.modelData !== undefined && item.index !== undefined && item.color !== undefined && String(item.color) !== "#00000000")
                found.push(item.modelData.value);
            for (let i = 0; i < item.children.length; i++)
                visit(item.children[i]);
        }
        visit(window.contentItem.parent || window.contentItem);
        return found;
    }

    function move(y) {
        input.mouseMove(window.contentItem, 202, y);
    }

    Timer {
        interval: 80
        running: true
        repeat: true
        onTriggered: {
            switch (root.step++) {
            case 1:
                root.move(300);
                break;
            case 2:
                root.move(130);
                break;
            case 3:
                single.toggle();
                break;
            case 6:
                root.check(root.lit(), ["a"], "the open list lights the chosen folder");
                input.keyClick(Qt.Key_Return);
                break;
            case 8:
                root.check(single.value, "a", "Return keeps the folder");
                single.toggle();
                break;
            case 11:
                root.move(133);
                break;
            case 12:
                root.move(136);
                break;
            case 13:
                root.check(root.lit(), ["c"], "a moving pointer lights its row");
                input.keyClick(Qt.Key_Return);
                break;
            case 15:
                root.check(single.value, "c", "Return takes the row the pointer moved to");
                single.visible = false;
                root.move(300);
                break;
            case 22:
                root.move(214);
                break;
            case 23:
                multiple.toggle();
                break;
            case 27:
                // As in Omarchy's own list, Return means the first row here.
                root.check(root.lit(), [], "the list with ticks lights no row for a resting pointer");
                input.keyClick(Qt.Key_Return);
                break;
            case 28:
                root.check(multiple.values, ["a"], "Return ticks it");
                console.log("resting list tests passed");
                Qt.quit();
            }
        }
    }
}
