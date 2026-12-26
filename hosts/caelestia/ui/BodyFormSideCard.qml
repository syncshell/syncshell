pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import "."
import "../models/PanelModel.js" as Model
import qs.services

ColumnLayout {
    id: root
    required property var controller
    required property var owner
    // Set, not bound: a page edits its draft while it is built, and a binding
    // would then choose the page again in the middle of that.
    property string page: ""
    function choosePage() {
        var view = controller.view;
        page = !view.form ? "" : view.picking ? "picker" : view.form;
    }
    Component.onCompleted: choosePage()
    Connections {
        target: root.controller
        function onViewChanged() {
            root.choosePage();
        }
    }
    Loader {
        active: root.page !== ""
        Layout.fillWidth: true
        sourceComponent: ({
                "picker": picker,
                "settings": settings,
                "add-folder": folder,
                "share-folder": sharing,
                "device-folders": deviceFolders,
                "accept-device": acceptDevice,
                "add-device": device
            })[root.page] ?? null
    }
    StyledText {
        Layout.fillWidth: true
        // The footer is hidden while a form is open, so settings errors show here.
        text: root.owner.preferences.error || root.controller.error
        color: Model.statusColour(Colours.palette, "error")
        textFormat: Text.PlainText
        visible: !!text
        wrapMode: Text.Wrap
    }
    Component {
        id: folder
        BodyTabFoldersAddForm {
            controller: root.controller
            onBrowseRequested: root.controller.update({
                picking: true
            })
        }
    }
    Component {
        id: sharing
        BodyTabFoldersShareForm {
            controller: root.controller
        }
    }
    Component {
        id: deviceFolders
        BodyTabDevicesFoldersForm {
            controller: root.controller
        }
    }
    Component {
        id: acceptDevice
        BodyTabDevicesAcceptForm {
            controller: root.controller
        }
    }
    Component {
        id: device
        BodyTabDevicesAddForm {
            controller: root.controller
        }
    }
    Component {
        id: settings
        SettingsPage {
            controller: root.controller
            owner: root.owner
        }
    }
    Component {
        id: picker
        BodyTabFoldersAddFormPicker {
            initialPath: root.controller.view.draft.path || ""
            onSelected: path => {
                root.controller.draft({
                    path: path
                });
                root.controller.update({
                    picking: false
                });
                root.controller.restoreFocus("form");
            }
            onCancelled: {
                root.controller.update({
                    picking: false
                });
                root.controller.restoreFocus("form");
            }
        }
    }
}
