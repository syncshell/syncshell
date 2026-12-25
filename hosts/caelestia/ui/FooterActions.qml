pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "."

ColumnLayout {
    id: root
    required property var controller
    readonly property Item settingsTrigger: settingsButton
    signal settingsRequested(Item trigger)
    RowLayout {
        SharedWidgetTextButton {
            caption: "Web UI"
            icon: "open_in_new"
            disabled: !root.controller.service.online || root.controller.busy
            onClicked: root.controller.service.openWebUi()
        }
        // Omarchy's placeholders: visible, inactive, with a tooltip.
        Repeater {
            model: ["TUI", "GUI"]
            SharedWidgetTextButton {
                required property string modelData
                caption: modelData
                help: "To be added soon."
                // Disabled look and no clicks, but enabled so hover shows the tooltip.
                disabled: true
                enabled: true
                activeFocusOnTab: false
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        SharedWidgetTextButton {
            Layout.fillWidth: true
            caption: "Rescan all folders"
            icon: "refresh"
            busyCaption: "Rescanning..."
            busy: root.controller.service.rescanAllShown
            warnsBusy: true
            help: "Rescan all folders for local changes."
            disabled: root.controller.service.rescanAllShown || !root.controller.fresh || root.controller.busy || !root.controller.service.folders.some(f => !f.paused)
            onClicked: root.controller.service.rescanAllFolders()
        }
        SharedWidgetTextButton {
            Layout.fillWidth: true
            caption: "Refresh Sync.status"
            icon: "monitor_heart"
            busyCaption: "Rechecking Syncthing"
            help: "Request latest Syncthing state.\nActive folders with current errors\nrescanned and errors rechecked."
            busy: root.controller.service.refreshShown
            warnsBusy: true
            disabled: root.controller.service.refreshShown || !root.controller.service.online || root.controller.service.busy
            onClicked: root.controller.service.refreshByHand()
        }
        SharedWidgetIconButton {
            id: settingsButton
            icon: "settings"
            help: "Settings"
            disabled: root.controller.busy
            onClicked: root.settingsRequested(settingsButton)
        }
    }
}
