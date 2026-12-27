pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import "."
import "../models/PanelModel.js" as Model

ColumnLayout {
    id: root
    required property var controller
    property bool brandedIcon: false
    readonly property var service: controller.service
    readonly property var totals: Model.totals(service.folders)
    readonly property string iconVariant: Model.statusVariant(service)
    readonly property bool serviceStopped: Model.serviceStopped(service)
    readonly property string statusError: Model.serviceError(service)
    RowLayout {
        spacing: Tokens.spacing.medium
        Item {
            implicitWidth: Tokens.font.icon.large.pointSize * 2
            implicitHeight: implicitWidth
            opacity: root.iconVariant === "pause" || !root.service.online ? 0.5 : 1
            SharedWidgetMonoIcon {
                anchors.fill: parent
                visible: !root.brandedIcon
                source: Model.statusIconUrl(root.service.bundleRoot, root.iconVariant, true)
                tint: Colours.palette.m3onSurface
            }
            Image {
                anchors.fill: parent
                visible: root.brandedIcon
                source: root.brandedIcon ? Model.statusIconUrl(root.service.bundleRoot, root.iconVariant, false) : ""
                sourceSize.width: width
                sourceSize.height: height
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small
                StyledText {
                    text: "Syncshell"
                    font: Tokens.font.title.medium
                    Layout.alignment: Qt.AlignBaseline
                }
                StyledText {
                    text: "(BACKEND: SYNCTHING)"
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.label.medium
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignBaseline
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.small
                StyledText {
                    Layout.preferredWidth: implicitWidth
                    Layout.minimumWidth: 0
                    text: root.service.knownDeviceName || "This device"
                    textFormat: Text.PlainText
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.label.medium
                    elide: Text.ElideRight
                }
                SharedWidgetIdCopyButton {
                    visible: value !== ""
                    value: root.service.knownDeviceId
                    font: Tokens.font.label.medium
                    help: "Copy device ID"
                    onCopySucceeded: root.controller.showNotice("Device ID copied", 5000)
                }
            }
        }
        // Omarchy hides the toggle when this host may not control the service.
        StyledSwitch {
            visible: root.service.canControlService
            checked: root.service.lifecycle.active === true
            disabled: root.service.serviceToggling || !!root.controller.view.form || !!root.controller.view.confirmation
            onToggled: {
                root.controller.requestServiceToggle();
                checked = Qt.binding(() => root.service.lifecycle.active === true);
            }
            SharedWidgetToolTip {
                visible: switchHover.hovered
                text: root.service.lifecycle.active === true ? "Stop syncing" : "Start syncing"
            }
            HoverHandler {
                id: switchHover
            }
        }
    }
    StyledText {
        Layout.fillWidth: true
        text: root.statusError || Model.connectionMessage(root.service)
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        visible: text !== ""
        color: Model.statusColour(Colours.palette, Model.connectionRole(root.service))
    }
    StyledText {
        Layout.fillWidth: true
        text: root.controller.appWarning
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        visible: text !== ""
        color: Model.statusColour(Colours.palette, "warning")
    }
    // Omarchy shows an action notice in green for 10 s, then fades it out.
    property string shownNotice: ""
    property bool noticeShown: false
    property bool localNotice: false
    function showNotice(text, duration, local) {
        shownNotice = text;
        localNotice = local;
        noticeShown = true;
        noticeFade.stop();
        noticeDisplay.interval = duration;
        noticeDisplay.restart();
    }
    Connections {
        target: root.service
        function onActionNoticeChanged() {
            if (!root.service.actionNotice)
                return;
            root.showNotice(root.service.actionNotice, 10000, false);
        }
    }
    Connections {
        target: root.controller
        function onNoticeRequested(text, duration) {
            root.showNotice(text, duration, true);
        }
    }
    Timer {
        id: noticeDisplay
        interval: 10000
        onTriggered: {
            root.noticeShown = false;
            noticeFade.restart();
        }
    }
    Timer {
        id: noticeFade
        interval: 350
        onTriggered: if (!root.noticeShown)
            root.shownNotice = ""
    }
    StyledText {
        Layout.fillWidth: true
        visible: root.shownNotice !== "" && (!root.serviceStopped || root.localNotice)
        text: root.shownNotice
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        font: Tokens.font.label.medium
        color: Model.statusColour(Colours.palette, "success")
        opacity: root.noticeShown ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: root.noticeShown ? 0 : 350
                easing.type: Easing.OutCubic
            }
        }
    }
    SharedWidgetInfoPair {
        Layout.fillWidth: true
        // Omarchy sets the counts off from the lines above.
        Layout.topMargin: Tokens.spacing.medium - root.spacing
        label: "Folders"
        value: root.service.online ? String(root.service.folderCount) : "—"
    }
    SharedWidgetInfoPair {
        Layout.fillWidth: true
        label: "Devices"
        value: root.service.online ? root.service.connectedDeviceCount + " of " + root.service.deviceCount + " connected" : "—"
    }
    SharedWidgetInfoPair {
        Layout.fillWidth: true
        label: "Tracked"
        value: root.service.online ? Model.fileCount(root.totals.files) + " · " + Model.bytes(root.totals.bytes) : "—"
    }

}
