pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import "."
import "../models/PanelModel.js" as Model

// Omarchy shows pending requests under each tab's card. Caelestia's tabs
// share one toolbar, so there is no BodyTabFolders or BodyTabDevices file;
// each tab page holds one of these instead.
ColumnLayout {
    id: root
    required property var controller
    signal formRequested(string kind, var target, Item trigger)
    property bool folders: true
    readonly property var rows: folders ? controller.service.pendingFolderOffers().map(offer => ({
                value: offer.folderId + "\n" + offer.deviceId,
                label: offer.label || offer.folderId,
                trailing: "(by " + controller.service.deviceName(offer.deviceId) + ")",
                info: Model.offerHelp(offer, controller.service.deviceName(offer.deviceId)),
                offer: offer
            })) : controller.service.pendingDevices.map(device => ({
                value: device.id,
                label: device.name || device.id,
                offer: device
            }))
    property string selectedValue: ""
    readonly property var selected: rows.find(row => row.value === selectedValue) || rows[0] || null
    visible: rows.length > 0
    SharedWidgetCaption {
        text: root.folders ? "Pending folder requests" : "Pending device requests"
    }
    SharedWidgetToolbar {
        Layout.fillWidth: true
        SharedWidgetDropdown {
            Layout.fillWidth: true
            options: root.rows
            help: root.folders || !root.selected ? "" : "Remote device " + root.selected.label + " attempted to connect."
            value: root.selected ? root.selected.value : ""
            onChosen: value => root.selectedValue = value
        }
        SharedWidgetIconButton {
            id: accept
            icon: "check"
            success: true
            help: root.folders ? (root.selected?.offer.encrypted ? "Open Web UI to set up this encrypted share" : "Accept folder request") : "Accept remote device request"
            disabled: !root.selected || root.controller.busy || !root.controller.fresh
            onClicked: root.formRequested(root.folders ? "add-folder" : "accept-device", root.selected.offer, accept)
        }
        SharedWidgetIconButton {
            icon: "close"
            danger: true
            help: root.folders ? "Reject folder request" : "Dismiss incoming device request"
            disabled: !root.selected || root.controller.busy || !root.controller.fresh
            onClicked: {
                const offer = root.selected.offer;
                if (root.folders)
                    root.controller.requestConfirmation("folder.dismiss-pending", {
                        folderId: offer.folderId,
                        pendingDeviceId: offer.deviceId
                    }, {
                        name: offer.label || offer.folderId,
                        by: root.controller.service.deviceName(offer.deviceId)
                    });
                else
                    root.controller.requestConfirmation("device.dismiss-pending", {
                        deviceId: offer.id,
                        deviceName: offer.name || ""
                    }, {
                        name: offer.name,
                        id: offer.id
                    });
            }
        }
    }
    SharedWidgetCaption {
        Layout.fillWidth: true
        visible: root.folders && !!root.selected?.offer.encrypted
        text: "Encrypted or untrusted shares require setup in Web UI."
        color: Model.statusColour(Colours.palette, "warning")
        wrapMode: Text.Wrap
    }
}
