pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "UiConstants.js" as UiConstants

Column {
    id: root

    property var controller
    property var syncthing
    // Not `fresh`: that drops for a moment whenever one request fails.
    readonly property bool connected: !!syncthing && syncthing.online
    property color foreground: Commons.Color.foreground
    property color urgent: Commons.Color.urgent
    required property color warning
    required property color success
    property string fontFamily: Style.font.family
    property var keyboardCursor: null
    readonly property var keyboardRows: [[copyDeviceIdButton]]
    signal actionHovered(Item action)

    width: parent ? parent.width : implicitWidth
    spacing: Style.space(12)

    Item {
        id: header
        width: parent.width
        implicitHeight: hero.implicitHeight
        readonly property bool serviceAvailable: root.syncthing ? root.syncthing.canControlService : false
        readonly property bool serviceActive: root.syncthing ? root.syncthing.serviceActive : false
        readonly property bool serviceBusy: root.syncthing ? root.syncthing.serviceActionRunning : false

        PanelHero {
            id: hero
            width: parent.width
            title: "Syncshell"
            meta: root.controller.localDeviceName
            metaOpacity: 0
            iconSize: Style.font.displayLarge + Style.spacing.md
            foreground: root.foreground
            fontFamily: root.fontFamily
            iconOpacity: root.syncthing && root.syncthing.online && (!root.syncthing.serviceAvailable || root.syncthing.serviceActive) ? 1.0 : 0.5
            iconComponent: Component {
                Item {
                    width: hero.iconSize
                    height: width

                    SharedWidgetMonoIcon {
                        anchors.fill: parent
                        source: root.controller.themedIconSource
                        tint: root.foreground
                        visible: root.controller.themedIcon
                    }

                    Image {
                        anchors.fill: parent
                        source: root.controller.syncthingIconSource
                        sourceSize.width: width
                        sourceSize.height: height
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        visible: !root.controller.themedIcon
                    }
                }
            }
            trailingControl: Component {
                ToggleSwitch {
                    id: powerSwitch
                    visible: header.serviceAvailable
                    checked: header.serviceActive
                    busy: header.serviceBusy
                    trackHeight: Style.space(16)
                    cursorPad: Style.space(4)
                    foreground: hero.foreground
                    onToggled: root.controller.toggleSyncing()

                    SharedWidgetToolTip {
                        visible: powerSwitch.containsMouse
                        text: root.controller.toggleHint
                        fontFamily: hero.fontFamily
                    }
                }
            }
        }

        // Beside the title and on its baseline, in the style of the device name.
        Text {
            id: backendText
            readonly property real titleTop: (hero.height - titleMetrics.height - Style.space(2) - deviceNameText.implicitHeight) / 2
            anchors.left: deviceMetaRow.left
            anchors.leftMargin: titleMetrics.advanceWidth(hero.title) + Style.space(6)
            anchors.right: deviceMetaRow.right
            y: hero.y + titleTop + titleMetrics.ascent - baselineOffset
            text: "(BACKEND: SYNCTHING)"
            textFormat: Text.PlainText
            color: deviceNameText.color
            font: deviceNameText.font
            elide: Text.ElideRight
        }

        FontMetrics {
            id: titleMetrics
            font.family: root.fontFamily
            font.pixelSize: Style.font.title
            font.bold: true
        }

        Item {
            id: deviceMetaRow
            anchors.left: hero.left
            anchors.leftMargin: hero.iconSize + Style.space(14)
            anchors.right: hero.right
            anchors.rightMargin: hero.trailingInset
            anchors.bottom: hero.bottom
            height: Math.max(deviceNameText.implicitHeight, copyDeviceIdButton.height)

            Text {
                id: deviceNameText
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, Math.max(0, deviceMetaRow.width - (copyDeviceIdButton.visible ? copyDeviceIdButton.width + Style.space(4) : 0)))
                text: root.controller.localDeviceName.toUpperCase()
                textFormat: Text.PlainText
                color: Qt.darker(root.foreground, 1.4)
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
                font.bold: true
                font.letterSpacing: 1.2
                elide: Text.ElideRight
            }

            SharedWidgetIdCopyButton {
                id: copyDeviceIdButton
                anchors.left: deviceNameText.right
                anchors.leftMargin: Style.space(4)
                anchors.verticalCenter: parent.verticalCenter
                visible: root.syncthing && root.syncthing.displayDeviceId !== ""
                height: Math.round(deviceNameText.implicitHeight)
                value: root.syncthing ? root.syncthing.displayDeviceId : ""
                notice: "Device ID copied"
                helpText: "Copy device ID"
                controller: root.controller
                foreground: root.foreground
                fontFamily: root.fontFamily
                fontSize: Math.max(Style.space(8), Style.font.caption - 1)
                hasCursor: root.keyboardCursor === copyDeviceIdButton
                onHovered: function (hovered) {
                    if (hovered)
                        root.actionHovered(copyDeviceIdButton);
                }
            }
        }
    }

    Text {
        visible: root.controller.visibleWarning !== ""
        width: parent.width
        text: root.controller.visibleWarning
        textFormat: Text.PlainText
        color: root.controller.managedStop || (root.syncthing && ["core-starting", "starting"].indexOf(root.syncthing.phase) >= 0) ? Qt.darker(root.foreground, 1.4) : root.warning
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
        wrapMode: Text.Wrap
    }

    Text {
        visible: root.controller.appWarning !== ""
        width: parent.width
        text: root.controller.appWarning
        textFormat: Text.PlainText
        color: root.warning
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
        wrapMode: Text.Wrap
    }

    Text {
        visible: root.controller.visibleError !== ""
        width: parent.width
        text: root.controller.visibleError
        textFormat: Text.PlainText
        color: root.urgent
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
        wrapMode: Text.Wrap
    }

    Text {
        visible: root.controller.displayedNotice !== ""
        width: parent.width
        text: root.controller.displayedNotice
        textFormat: Text.PlainText
        opacity: root.controller.noticeShown ? 1 : 0
        color: root.success
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
        wrapMode: Text.Wrap

        Behavior on opacity {
            NumberAnimation {
                duration: root.controller.noticeShown ? 0 : UiConstants.NOTICE_FADE_MS
                easing.type: Easing.OutCubic
            }
        }
    }

    Column {
        width: parent.width
        spacing: Style.spacing.labelGap

        SharedWidgetInfoPair {
            label: "Folders"
            value: root.connected ? String(root.syncthing.folderCount) : "—"
            foreground: root.foreground
            fontFamily: root.fontFamily
        }
        SharedWidgetInfoPair {
            label: "Devices"
            value: root.connected ? root.syncthing.connectedDeviceCount + " of " + root.syncthing.deviceCount + " connected" : "—"
            foreground: root.foreground
            fontFamily: root.fontFamily
        }
        SharedWidgetInfoPair {
            label: "Tracked"
            value: root.connected ? root.controller.fileCount(root.controller.trackedFiles) + " · " + root.controller.formatBytes(root.controller.trackedBytes) : "—"
            foreground: root.foreground
            fontFamily: root.fontFamily
        }
    }
}
