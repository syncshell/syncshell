import QtQuick
import QtQuick.Window
import QtTest
import Quickshell
import "../hosts/omarchy/ui"

// A question opens with its safe answer, also right under a resting pointer.
// Only a pointer that moves selects.
ShellRoot {
    id: root

    property int step: 0
    property int shown: -1
    property int menuIndex: 0
    property int answered: -1

    readonly property var cases: [
        { name: "question", item: confirm, start: 0, label: "Remove device", index: 1 },
        { name: "choice", item: choice, start: 0, label: "Manual port", index: 1 },
        { name: "removal question", item: removal, start: 2, label: "Remove with settings", index: 1 },
        { name: "settings menu", item: menu, start: 0, label: "Cleanly remove Syncthing plugin", index: 1 }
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

        SharedDialogConfirm {
            id: confirm
            anchors.fill: parent
            opened: root.shown === 0
            message: "Remove peer-laptop from this device?"
            confirmText: "Remove device"
        }

        SharedDialogChoice {
            id: choice
            anchors.fill: parent
            opened: root.shown === 1
            message: "Which port?"
            choices: ["Auto-port", "Manual port", "Cancel"]
        }

        SettingsSelfRemovalDialog {
            id: removal
            anchors.fill: parent
            opened: root.shown === 2
            onRemoveRequested: function (all) {
                root.answered = all ? 1 : 0;
            }
        }

        SettingsMenu {
            id: menu
            rows: ["Open settings file", "Cleanly remove Syncthing plugin", "Back [q/Esc]"].map(title => ({
                        title: title,
                        description: "description"
                    }))
            visible: root.shown === 3
            width: parent.width
            selectedIndex: root.menuIndex
            onHighlightRequested: function (index) {
                root.menuIndex = index;
            }
        }
    }

    function check(condition, message) {
        if (condition)
            return;
        console.error(message);
        Qt.exit(1);
        throw new Error(message);
    }

    function find(item, label) {
        if (item.text === label)
            return item;
        for (let i = 0; i < item.children.length; i++) {
            let found = find(item.children[i], label);
            if (found)
                return found;
        }
        return null;
    }

    function selected(entry) {
        return entry.item === confirm ? confirm.selectedIndex : entry.item === menu ? menuIndex : entry.item.selectedChoice;
    }

    property point spot

    Timer {
        interval: 80
        running: true
        repeat: true
        onTriggered: {
            var round = Math.floor(root.step / 12);
            var part = root.step++ % 12;
            if (round >= root.cases.length) {
                console.log("resting pointer tests passed");
                Qt.quit();
                return;
            }
            var entry = root.cases[round];
            if (part === 0)
                root.shown = round;
            else if (part === 1) {
                var target = root.find(entry.item, entry.label);
                root.spot = target.mapToItem(null, target.width / 2, target.height / 2);
                root.shown = -1;
            } else if (part === 2) {
                root.menuIndex = 0;
                input.mouseMove(window.contentItem, root.spot.x, root.spot.y);
            } else if (part === 3)
                root.shown = round;
            else if (part === 5)
                root.check(root.selected(entry) === entry.start, entry.name + " under a resting pointer selects " + root.selected(entry));
            else if (part === 6 || part === 7)
                input.mouseMove(window.contentItem, root.spot.x + part, root.spot.y + 2);
            else if (part === 8) {
                input.mouseMove(window.contentItem, root.spot.x + 12, root.spot.y + 3);
                root.check(root.selected(entry) === entry.index, entry.name + " does not follow a moving pointer");
            } else if (part === 10 && entry.item === removal) {
                // The keyboard went on; the click still means its own row.
                removal.selectedChoice = 2;
                input.mouseClick(window.contentItem, root.spot.x + 12, root.spot.y + 3);
                root.check(root.answered === 1, "a click answers with its own row");
            }
        }
    }
}
