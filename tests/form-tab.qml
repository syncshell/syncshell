import QtQuick
import QtQuick.Window
import QtTest
import Quickshell
import "../hosts/omarchy/ui"

// Tab reaches every usable button of a form and Return presses it, so no form
// needs the mouse for its last step.
ShellRoot {
    id: root

    property int step: 0
    property var calls: []
    readonly property string deviceId: "ABCDEFG-ABCDEFG-ABCDEFG-ABCDEFG-ABCDEFG-ABCDEFG-ABCDEFG-ABCDEFG"
    readonly property var forms: [
        { item: addFolder, buttons: ["CANCEL", "BROWSE", "NEW ID", "ADD FOLDER"] },
        { item: shareFolder, buttons: ["CANCEL", "SAVE SHARING"] },
        { item: addDevice, buttons: ["CANCEL", "ADD REMOTE DEVICE"] },
        { item: acceptDevice, buttons: ["CANCEL", "copy", "ACCEPT REMOTE DEVICE REQUEST"] },
        { item: deviceFolders, buttons: ["CANCEL", "SAVE SHARING"] }
    ]

    QtObject {
        id: service
        property bool online: true
        property bool folderMutationBusy: false
        property bool folderPreparationBusy: false
        property string folderPreparationError: ""
        property string folderMutationNotice: ""
        property string folderMutationError: ""
        property string folderMutationAction: ""
        property string localDeviceId: "LOCAL"
        function call(name) {
            root.calls = root.calls.concat([name]);
            return false;
        }
        function setFolderSharing() { return call("share"); }
        function addDevice() { return call("device"); }
        function removeDeviceFolderShares() { return call("unshare"); }
        function requestFolderIdSuggestion() { return call("new id"); }
    }

    QtObject {
        id: panel
        property var pendingOfferRows: []
        property var currentFolderRow: ({ id: "docs", label: "Docs", devices: [] })
        property bool folderShareOpen: true
        property bool addLabelFromOffer: false
        property bool addIdEdited: false
        function encryptedPendingOfferCount() { return 0; }
        function remoteDeviceRows() { return []; }
        function deviceOptions() { return [{ value: "a", label: "Phone" }]; }
        function nearbyDeviceOptions() { return [{ value: "", label: "Enter an ID" }]; }
        function folderById(id) { return { id: id, label: id }; }
        function browseForFolder() { service.call("browse"); }
        function submitAddFolder() { service.call("add"); }
        function closeAddFolder() { service.call("cancel"); }
        function showNotice() { service.call("copied"); }
    }

    Window {
        id: window
        visible: true
        width: 420
        height: 700

        TestCase {
            id: input
            when: false
        }

        FocusScope {
            anchors.fill: parent
            focus: true

            BodyTabFoldersAddForm {
                id: addFolder
                visible: false
                controller: panel
                syncthing: service
                warning: "#ebcb8b"
            }
            BodyTabFoldersShareForm {
                id: shareFolder
                visible: false
                controller: panel
                syncthing: service
                warning: "#ebcb8b"
            }
            BodyTabDevicesAddForm {
                id: addDevice
                visible: false
                controller: panel
                syncthing: service
                warning: "#ebcb8b"
            }
            BodyTabDevicesAcceptForm {
                id: acceptDevice
                visible: false
                controller: panel
                syncthing: service
                device: ({ id: root.deviceId, name: "Phone" })
            }
            BodyTabDevicesFoldersForm {
                id: deviceFolders
                visible: false
                controller: panel
                syncthing: service
                warning: "#ebcb8b"
                device: ({ id: root.deviceId, name: "Phone", folderIds: ["docs"], remoteFolderStates: { docs: "valid" } })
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

    // What makes each form ready to be sent.
    function fill() {
        addFolder.pathText = "/tmp/docs";
        addFolder.idText = "docs";
        addDevice.deviceId = deviceId;
        deviceFolders.draftFolderIds = [];
    }

    function name(item) {
        return item && item.hasOwnProperty("iconText") ? item.text || "copy" : "";
    }

    // One round of Tab; Return on the last button sends the form.
    function walk() {
        var seen = [], first = null;
        for (let press = 0; press < 20; press++) {
            input.keyClick(Qt.Key_Tab);
            var item = window.activeFocusItem;
            if (item === first)
                break;
            first = first || item;
            if (name(item))
                seen.push(name(item));
        }
        return seen;
    }

    Timer {
        interval: 80
        running: true
        repeat: true
        onTriggered: {
            var form = root.forms[Math.floor(root.step / 2)];
            if (root.step++ % 2 === 0) {
                if (!form) {
                    root.check(root.calls, ["add", "share", "device", "device", "unshare"], "Return presses the button");
                    console.log("form tab tests passed");
                    Qt.quit();
                    return;
                }
                root.forms.forEach(other => other.item.visible = other === form);
                Qt.callLater(root.fill);
                return;
            }
            root.check(root.walk(), form.buttons, "buttons reached in " + form.item);
            for (let press = 0; press < 20 && root.name(window.activeFocusItem) !== form.buttons[form.buttons.length - 1]; press++)
                input.keyClick(Qt.Key_Tab);
            input.keyClick(Qt.Key_Return);
        }
    }
}
