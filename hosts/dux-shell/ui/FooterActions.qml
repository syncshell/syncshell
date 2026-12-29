import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.Services
import "UiConstants.js" as UiConstants

ColumnLayout {
    id: root
    required property var controller
    property string pluginId: "syncshell"
    property bool settingsWaiting: false
    signal settingsOpening
    // DMS owns plugin settings in its own window; the gear opens them there
    // instead of Omarchy's in-panel SettingsMenu.
    function openSettings() {
        settingsOpening();
        settingsWaiting = true;
        PopoutService.openSettingsWithTab("plugins");
        finishSettings();
    }
    function finishSettings() {
        if (settingsWaiting && PopoutService.settingsModal) {
            PopoutService.settingsModal.openPluginSettings(pluginId);
            settingsWaiting = false;
        }
    }
    spacing: UiConstants.SECTION_SPACING
    Connections {
        target: PopoutService
        // DMS shows its pending tab right after publishing a lazily loaded
        // modal, which would replace the plugin page set here.
        function onSettingsModalChanged() {
            Qt.callLater(root.finishSettings);
        }
    }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: Theme.outlineWidth
        color: Theme.outlineVariant
    }
    // Dim without its program, but still there for a click or Return, which
    // then say what is missing.
    component AppButton: SharedWidgetTextButton {
        required property string app
        readonly property var apps: root.controller.apps
        text: "UI"
        horizontalPadding: Theme.spacingS
        help: apps ? apps.help(app) : ""
        dimmed: !!apps && !apps.found(app)
        onClicked: root.controller.startApp(app)
    }
    // Opening on the left, acting on the right.
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacingXS
        SharedWidgetTextButton {
            keyText: "[w]"
            text: "ebUI"
            horizontalPadding: Theme.spacingS
            enabled: !!root.controller.service && root.controller.service.online && !root.controller.busy
            onClicked: root.controller.service.openWebUi()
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
            // The rest of the row, so it always ends with the panel.
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            horizontalPadding: Theme.spacingS
            text: "Rescan all folders"
            busyText: "Rescanning..."
            iconName: "refresh"
            busy: !!root.controller.service && root.controller.service.rescanAllShown
            enabled: root.controller.fresh && !root.controller.busy && root.controller.service.folders.some(f => !f.paused)
            help: "Rescan all folders for local changes."
            onClicked: root.controller.service.rescanAllFolders()
        }
        SharedWidgetIconButton {
            iconName: "settings"
            help: "Settings"
            onClicked: root.openSettings()
        }
    }
}
