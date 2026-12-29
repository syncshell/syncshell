import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.DCommon.Widgets
import "../models/PanelModel.js" as Model
import "UiConstants.js" as UiConstants

ColumnLayout {
    id: root
    required property var controller
    property string iconStyle: "themed"
    readonly property var service: controller.service
    // Not `fresh`: that drops for a moment whenever one request fails.
    readonly property bool connected: !!service && service.online
    readonly property var totals: Model.totals(service ? service.folders : [])
    readonly property bool serviceStopped: Model.serviceStopped(service)
    readonly property string statusError: Model.serviceError(service)
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacingM
        SharedWidgetMonoIcon {
            size: 36
            variant: Model.statusVariant(root.service)
            themed: root.iconStyle === "themed"
            opacity: !root.service || !root.service.online || variant === "pause" ? 0.5 : 1
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingXS
                StyledText {
                    text: "Syncshell"
                    font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.Medium
                    Layout.alignment: Qt.AlignBaseline
                }
                SharedWidgetCaption {
                    text: "(BACKEND: SYNCTHING)"
                    wrapMode: Text.NoWrap
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignBaseline
                }
            }
            RowLayout {
                Layout.fillWidth: true
                SharedWidgetCaption {
                    text: root.service && root.service.knownDeviceName || "This device"
                    wrapMode: Text.NoWrap
                    Layout.preferredWidth: implicitWidth
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                }
                SharedWidgetIdCopyButton {
                    visible: value !== ""
                    value: root.service ? root.service.knownDeviceId : ""
                    fontSize: Theme.fontSizeSmall
                    helpText: "Copy device ID"
                    onCopySucceeded: root.controller.showNotice("Device ID copied", 5000)
                }
            }
        }
        Item {
            Layout.fillWidth: true
        }
        // Omarchy hides the toggle when this host may not control the service.
        DToggle {
            visible: !!root.service && root.service.canControlService
            hideText: true
            checked: !!root.service && root.service.lifecycle.active === true
            enabled: !!root.service && root.service.canControlService && !root.service.serviceToggling && !root.controller.form && !root.controller.confirmation
            onToggled: root.controller.requestServiceToggle(this)
            SharedWidgetToolTip {
                anchors.fill: parent
                text: root.service && root.service.lifecycle.active ? "Stop syncing" : "Start syncing"
            }
        }
    }
    StyledText {
        Layout.fillWidth: true
        text: root.statusError || Model.connectionMessage(root.service)
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        visible: text !== ""
        color: Theme[Model.connectionRole(root.service)]
    }
    StyledText {
        Layout.fillWidth: true
        text: root.controller.appWarning
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        visible: text !== ""
        color: Theme.warning
    }
    // Omarchy shows an action notice in green for a while, then fades it out
    // instead of keeping it in the header.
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
            root.showNotice(root.service.actionNotice, UiConstants.NOTICE_VISIBLE_MS, false);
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
        interval: UiConstants.NOTICE_VISIBLE_MS
        onTriggered: {
            root.noticeShown = false;
            noticeFade.restart();
        }
    }
    Timer {
        id: noticeFade
        interval: UiConstants.NOTICE_FADE_MS
        onTriggered: if (!root.noticeShown)
            root.shownNotice = ""
    }
    StyledText {
        Layout.fillWidth: true
        visible: root.shownNotice !== "" && (!root.serviceStopped || root.localNotice)
        text: root.shownNotice
        textFormat: Text.PlainText
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.success
        opacity: root.noticeShown ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: root.noticeShown ? 0 : UiConstants.NOTICE_FADE_MS
                easing.type: Easing.OutCubic
            }
        }
    }
    SharedWidgetInfoPair {
        Layout.fillWidth: true
        // Omarchy sets the counts off from the lines above.
        Layout.topMargin: Theme.spacingM - root.spacing
        label: "Folders"
        value: root.connected ? String(root.service.folderCount) : "—"
    }
    SharedWidgetInfoPair {
        Layout.fillWidth: true
        label: "Devices"
        value: root.connected ? root.service.connectedDeviceCount + " of " + root.service.deviceCount + " connected" : "—"
    }
    SharedWidgetInfoPair {
        Layout.fillWidth: true
        label: "Tracked"
        value: root.connected ? Model.fileCount(root.totals.files) + " · " + Model.bytes(root.totals.bytes) : "—"
    }

}
