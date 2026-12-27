import QtQuick
import QtQuick.Window
import QtTest
import Quickshell
import "../hosts/omarchy/ui"

// A double-click on "Cleanly remove" must not answer the question it opens.
ShellRoot {
    id: root

    property int step: 0
    property bool asked: false
    property string answer: ""

    Window {
        id: window
        visible: true
        width: 400
        height: 260

        TestCase {
            id: input
            when: false
        }

        SettingsMenu {
            id: menu
            rows: ["Open settings file", "Cleanly remove Syncthing plugin", "Back [q/Esc]"].map(title => ({
                        title: title,
                        description: "description"
                    }))
            width: parent.width
            onActivated: function (index) {
                root.asked = index === 1;
            }
        }

        SettingsSelfRemovalDialog {
            id: question
            anchors.fill: parent
            opened: root.asked
            onRemoveRequested: function (deletePluginSettings) {
                root.answer = deletePluginSettings ? "purge" : "remove";
            }
            onCanceled: root.answer = "cancel"
        }
    }

    function check(condition, message) {
        if (condition)
            return;
        console.error(message);
        Qt.exit(1);
        throw new Error(message);
    }

    function row(item, title) {
        if (item.text === title)
            return item;
        for (let i = 0; i < item.children.length; i++) {
            let found = row(item.children[i], title);
            if (found)
                return found;
        }
        return null;
    }

    function click(item, title, offset) {
        var spot = row(item, title).mapToItem(null, 60, offset);
        input.mouseClick(window.contentItem, spot.x, spot.y);
    }

    // The row reaches from above its title to below its description.
    readonly property var offsets: [-6, 10, 20, 34]

    Timer {
        interval: 100
        running: true
        repeat: true
        onTriggered: {
            var round = Math.floor(root.step / 10);
            var part = root.step++ % 10;
            if (round < root.offsets.length) {
                if (part === 2) {
                    root.asked = false;
                    root.answer = "";
                } else if (part === 3 || part === 5)
                    root.click(menu, "Cleanly remove Syncthing plugin", root.offsets[round]);
                else if (part === 6)
                    root.check(root.asked && root.answer === "", "a double-click at " + root.offsets[round] + " answered: " + root.answer);
                return;
            }
            if (part === 0)
                root.click(question, "Remove, keep settings", 8);
            else if (part === 2) {
                root.check(root.answer === "remove", "a later click answers");
                console.log("removal question tests passed");
                Qt.quit();
            }
        }
    }
}
