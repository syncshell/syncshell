import QtQuick
import QtQuick.Window
import QtTest
import Quickshell
import "../hosts/omarchy/controllers"
import "../hosts/omarchy/ui"

// "Cancel" in a question about the add form must keep the form and its text,
// by mouse as by keyboard. A press elsewhere in the panel leaves the form.
ShellRoot {
    id: root

    property int step: 0

    PanelController {
        id: panel
        opened: true
    }

    Window {
        id: window
        visible: true
        width: 900
        height: 700

        TestCase {
            id: input
            when: false
        }

        Item {
            id: side
            x: 450
            width: 440
            height: parent.height

            BodyTabFolders {
                id: overview
                width: parent.width
                cardAnchor: side
                controller: panel
                warning: "#ebcb8b"
                success: "#a3be8c"
                syncColor: "#88c0d0"
            }

            SharedDialogConfirm {
                id: question
                anchors.fill: parent
                opened: panel.folderConfirmOpen
                z: 10
                message: "Create directory?"
                confirmText: "Create and add"
                onCanceled: panel.declineFolderAction()
                onConfirmed: panel.confirmFolderAction()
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

    function button(label) {
        function visit(item) {
            if (item.text === label)
                return item.parent;
            for (let i = 0; i < item.children.length; i++) {
                let found = visit(item.children[i]);
                if (found)
                    return found;
            }
            return null;
        }
        return visit(question);
    }

    function openForm() {
        panel.addOpen = true;
        overview.addPathText = "/tmp/not-there";
    }

    function ask() {
        panel.folderCreationArgs = {
            path: "/tmp/not-there"
        };
        panel.folderConfirmAction = "create";
    }

    function checkKept(how) {
        check(!panel.folderConfirmOpen, how + " closes the question");
        check(panel.addOpen, how + " keeps the form open");
        check(overview.addPathText === "/tmp/not-there", how + " keeps the path");
    }

    Timer {
        interval: 60
        running: true
        repeat: true
        onTriggered: {
            switch (root.step++) {
            case 2:
                root.openForm();
                break;
            case 5:
            case 9:
            case 13:
                root.ask();
                break;
            case 7:
                panel.declineFolderAction();
                break;
            case 8:
                root.checkKept("Cancel by keyboard");
                break;
            case 11:
                input.mouseClick(root.button("Cancel"));
                break;
            case 12:
                root.checkKept("Cancel by mouse");
                break;
            case 15:
                input.mouseClick(root.button("Create and add"));
                break;
            case 16:
                root.checkKept("Create and add");
                break;
            case 18:
                input.mouseClick(side, 200, 600);
                break;
            case 21:
                root.check(!panel.addOpen, "a press elsewhere leaves the form");
                root.check(overview.addPathText === "", "leaving the form forgets the path");
                console.log("folder question tests passed");
                Qt.quit();
            }
        }
    }
}
