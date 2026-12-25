import QtQuick
import QtQuick.Layouts

// Omarchy's footer: launchers on one row, the panel-wide actions and settings
// on the next, both captions in Omarchy's words.
ColumnLayout {
    id: root
    required property var host
    readonly property var style: host.style
    readonly property var controller: host.controller
    readonly property var service: host.service
    spacing: root.style.spacing
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: root.style.palette.border
        // On the rule, so the panel keeps its height while something runs.
        Loader {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            active: root.service.busy || root.service.refreshing
            sourceComponent: root.style.busyIndicator
        }
    }
    Row {
        spacing: root.style.spacing
        SharedWidgetTextButton {
            style: root.style
            text: "Web UI"
            enabled: root.service.online && !root.controller.blocked
            onClicked: root.service.openWebUi()
        }
        Repeater {
            model: ["TUI", "GUI"]
            SharedWidgetTextButton {
                required property string modelData
                style: root.style
                text: modelData
                enabled: false
                disabledReason: "To be added soon."
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: root.style.spacing
        // Fixed shares, so nothing moves; "Rechecking Syncthing" is the longest.
        SharedWidgetTextButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.preferredHeight: root.style.smallControlHeight
            Layout.horizontalStretchFactor: 46
            compact: true
            style: root.style
            size: "secondary"
            text: "Rescan all folders"
            busyText: "Rescanning..."
            busyTone: "warning"
            busy: root.service.rescanAllShown
            enabled: root.service.rescanAllShown || root.service.online && !root.controller.blocked && (root.service.folders || []).some(folder => !folder.paused)
            help: "Rescan all folders for local changes."
            onClicked: root.service.rescanAllFolders()
        }
        SharedWidgetTextButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.preferredHeight: root.style.smallControlHeight
            Layout.horizontalStretchFactor: 54
            compact: true
            objectName: "refresh"
            style: root.style
            size: "secondary"
            text: "Refresh Sync.status"
            busyText: "Rechecking Syncthing"
            busyTone: "warning"
            busy: root.service.refreshShown
            enabled: root.service.refreshShown || root.service.online && !root.controller.blocked
            help: "Request latest Syncthing state.\nActive folders with current errors\nrescanned and errors rechecked."
            onClicked: root.service.refreshByHand()
        }
        SharedWidgetIconButton {
            objectName: "settings"
            style: root.style
            text: "Settings"
            actionIcon: "settings"
            help: "Settings"
            onClicked: source => {
                root.controller.rememberTrigger(source);
                root.host.settings.begin();
            }
        }
    }
}
