import QtQuick
import QtQuick.Layouts
import "../models/PanelModel.js" as Model

// Omarchy's header: status icon, "Syncshell" with the device name and its ID
// copy, the service switch; the status or error line, a passing notice, then
// the folder, device and tracked totals.
ColumnLayout {
    id: root
    required property var style
    required property var controller
    readonly property var service: controller.service
    readonly property bool canControl: service.canControlService === true
    spacing: 4
    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        SharedWidgetMonoIcon {
            style: root.style
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            monochrome: root.service.monochromeIcon === true
            opacity: root.service.online ? 1 : 0.5
            source: Qt.resolvedUrl("../../../assets/" + (monochrome ? "mono/" : "")
                + "status-" + Model.iconVariant(root.service) + ".svg")
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            RowLayout {
                spacing: 6
                SharedWidgetNativeText {
                    style: root.style
                    text: "Syncshell"
                    size: "title"
                    strong: true
                    Layout.alignment: Qt.AlignBaseline
                }
                SharedWidgetCaption {
                    style: root.style
                    text: "(BACKEND: SYNCTHING)"
                    Layout.alignment: Qt.AlignBaseline
                }
            }
            RowLayout {
                spacing: 2
                SharedWidgetCaption {
                    style: root.style
                    text: root.service.knownDeviceName || "This device"
                }
                SharedWidgetIdCopyButton {
                    controller: root.controller
                    style: root.style
                    visible: value !== ""
                    value: root.service.knownDeviceId
                    notice: "Device ID copied"
                    size: "caption"
                    symbolSize: 12
                    help: "Copy device ID"
                }
            }
        }
        Item {
            Layout.fillWidth: true
        }
        // Omarchy hides the switch when this host may not control the service.
        Loader {
            id: serviceSwitch
            objectName: "service-switch"
            visible: root.canControl
            active: visible
            sourceComponent: root.style.toggle
            SharedWidgetHoverHelp {
                style: root.style
                text: root.service.lifecycle.active === true ? "Stop syncing" : "Start syncing"
            }
            Binding {
                target: serviceSwitch.item
                property: "checked"
                value: root.service.lifecycle.active === true
            }
            Binding {
                target: serviceSwitch.item
                property: "enabled"
                value: root.canControl && !root.service.serviceToggling
            }
            Connections {
                target: serviceSwitch.item
                function onToggled() { root.controller.requestServiceToggle(); }
            }
        }
    }
    SharedWidgetNativeText {
        objectName: "connection-error"
        style: root.style
        Layout.fillWidth: true
        text: Model.serviceError(root.service) || Model.connectionMessage(root.service)
        tone: Model.connectionRole(root.service)
        visible: text !== ""
    }
    SharedWidgetNativeText {
        objectName: "app-warning"
        style: root.style
        Layout.fillWidth: true
        text: root.controller.appWarning
        tone: "warning"
        visible: text !== ""
    }
    // Omarchy's passing notice, green, under the status.
    SharedWidgetNativeText {
        objectName: "action-notice"
        style: root.style
        Layout.fillWidth: true
        text: root.service.actionNotice
        tone: "success"
        visible: text !== ""
    }
    SharedWidgetInfoPair {
        style: root.style
        Layout.fillWidth: true
        valueAlignment: Text.AlignRight
        label: "Folders"
        value: root.service.online ? String(root.service.folderCount) : "—"
    }
    SharedWidgetInfoPair {
        style: root.style
        Layout.fillWidth: true
        valueAlignment: Text.AlignRight
        label: "Devices"
        value: root.service.online ? root.service.connectedDeviceCount + " of " + root.service.deviceCount + " connected" : "—"
    }
    SharedWidgetInfoPair {
        style: root.style
        Layout.fillWidth: true
        objectName: "tracked-totals"
        valueAlignment: Text.AlignRight
        label: "Tracked"
        value: root.service.online ? Model.fileCount(root.controller.tracked.files) + " · " + Model.bytes(root.controller.tracked.bytes) : "—"
    }
}
