pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import "."

// Opening on the left, acting on the right.
RowLayout {
    id: root
    required property var controller
    readonly property var service: controller.service
    readonly property Item settingsTrigger: settingsButton
    signal settingsRequested(Item trigger)

    // Dim without its program, but still there for a click or Return, which
    // then say what is missing.
    component AppButton: SharedWidgetTextButton {
        required property string app
        caption: "UI"
        // They never work, and the row needs the room.
        fitCaption: true
        horizontalPadding: Tokens.padding.small
        help: root.service.apps.help(app)
        dimmed: !root.service.apps.found(app)
        onClicked: root.controller.startApp(app)
    }

    SharedWidgetTextButton {
        keyText: "[w]"
        caption: "ebUI"
        fitCaption: true
        horizontalPadding: Tokens.padding.small
        disabled: !root.service.online || root.controller.busy
        onClicked: root.service.openWebUi()
    }
    AppButton {
        app: "tui"
        keyText: "[T]"
    }
    AppButton {
        app: "gui"
        keyText: "[G]"
    }
    SharedWidgetTextButton {
        id: rescanButton
        // The rest of the row, so it always ends with the panel.
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        horizontalPadding: Tokens.padding.small
        caption: "Rescan all folders"
        icon: "refresh"
        busyCaption: "Rescanning..."
        busy: root.service.rescanAllShown
        warnsBusy: true
        help: "Rescan all folders for local changes."
        disabled: root.service.rescanAllShown || !root.controller.fresh || root.controller.busy || !root.service.folders.some(f => !f.paused)
        onClicked: root.service.rescanAllFolders()
    }
    SharedWidgetIconButton {
        id: settingsButton
        Layout.preferredWidth: rescanButton.height
        Layout.preferredHeight: rescanButton.height
        icon: "settings"
        help: "Settings"
        disabled: root.controller.busy
        onClicked: root.settingsRequested(settingsButton)
    }
}
