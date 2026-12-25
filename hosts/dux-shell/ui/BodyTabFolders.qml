import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.DCommon.Widgets
import "../models/PanelModel.js" as Model

ColumnLayout {
    id: root
    required property var controller
    property var parentPopout: null
    spacing: Theme.spacingS
    readonly property var offers: controller.service ? controller.service.pendingFolderOffers() : []
    readonly property string placeholder: Model.folderPlaceholder(controller.service)
    readonly property bool empty: placeholder !== ""
    function focusSelector() {
        if (empty)
            return false;
        selector.focusTrigger();
        return true;
    }
    SharedWidgetToolbar {
        selector: [
            BodyTabFoldersSelector {
                id: selector
                visible: !root.empty
                Layout.fillWidth: true
                controller: root.controller
                parentPopout: root.parentPopout
            },
            SharedWidgetCaption {
                visible: root.empty
                Layout.fillWidth: true
                text: root.placeholder
            }
        ]
        SharedWidgetIconButton {
            iconName: "add"
            help: "Add folder (locally)"
            enabled: root.controller.fresh && !root.controller.busy
            onClicked: root.controller.begin("add-folder", {}, this)
        }
        SharedWidgetIconButton {
            visible: !root.empty
            iconName: "share"
            help: "Share folder\n(other device)"
            enabled: !!root.controller.folder && root.controller.fresh && !root.controller.busy
            onClicked: root.controller.begin("share-folder", root.controller.folder, this)
        }
        SharedWidgetIconButton {
            visible: !root.empty
            readonly property bool paused: !!root.controller.folder && root.controller.folder.paused
            iconName: paused ? "link" : "close"
            help: root.controller.folder ? (paused ? "Link folder" : "Unlink folder (locally)") : "Select a folder"
            success: paused
            danger: !paused
            busy: !!root.controller.service && root.controller.service.busy && ["folder.pause", "folder.resume"].indexOf(root.controller.service._actionName) >= 0
            enabled: !!root.controller.folder && root.controller.fresh && !root.controller.busy
            onClicked: root.controller.toggleFolder(this)
        }
    }
    BodyTabFoldersCard {
        visible: !root.empty
        Layout.fillWidth: true
        controller: root.controller
    }
    // Omarchy's pending requests: one selector with accept and reject.
    BodyPendingRequests {
        title: "Pending folder requests"
        rows: root.offers
        options: root.offers.map(offer => ({
                    value: offer.folderId + "\n" + offer.deviceId,
                    label: offer.label,
                    description: "from " + root.controller.service.deviceName(offer.deviceId) + (offer.label === offer.folderId ? "" : " · " + offer.folderId)
                }))
        enabled: root.controller.fresh && !root.controller.busy
        acceptHelp: selected && selected.encrypted ? "Open Web UI to set up this encrypted share" : "Accept folder request"
        rejectHelp: "Reject folder request"
        note: selected && selected.encrypted ? "Encrypted or untrusted shares require setup in Web UI." : ""
        parentPopout: root.parentPopout
        onAccepted: (offer, source) => offer.encrypted ? root.controller.service.openWebUi() : root.controller.begin("add-folder", offer, source)
        onRejected: (offer, source) => root.controller.requestConfirmation("folder.dismiss-pending", Object.assign({
                    deviceName: root.controller.service.deviceName(offer.deviceId)
                }, offer), source)
    }
    // Spare tab height goes below everything, so both tabs keep one panel
    // height while the card stays as compact as Omarchy's.
    Item {
        visible: !root.empty
        Layout.fillHeight: true
    }
}
