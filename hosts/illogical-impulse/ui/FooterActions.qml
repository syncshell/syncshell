import QtQuick
import QtQuick.Layouts

// Omarchy's footer: the programs, the rescan and the settings in one row, in
// Omarchy's words.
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
            active: root.service.busy
            sourceComponent: root.style.busyIndicator
        }
    }
    component RowButton: SharedWidgetTextButton {
        Layout.preferredHeight: root.style.smallControlHeight
        compact: true
        style: root.style
        size: "secondary"
    }
    // Dim without its program, but still there for a click or Return, which
    // then say what is missing.
    component AppButton: RowButton {
        required property string app
        objectName: app
        text: "UI"
        help: root.service.apps.help(app)
        dimmed: !root.service.apps.found(app)
        onClicked: root.controller.startApp(app)
    }
    // Opening on the left, acting on the right.
    RowLayout {
        Layout.fillWidth: true
        spacing: root.style.spacing / 2
        RowButton {
            objectName: "web-ui"
            keyText: "[w]"
            text: "ebUI"
            enabled: root.service.online && !root.controller.blocked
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
        RowButton {
            // The rest of the row, so it always ends with the panel.
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            text: "Rescan all folders"
            busyText: "Rescanning..."
            busyTone: "warning"
            busy: root.service.rescanAllShown
            enabled: root.service.rescanAllShown || root.service.online && !root.controller.blocked && (root.service.folders || []).some(folder => !folder.paused)
            help: "Rescan all folders for local changes."
            onClicked: root.service.rescanAllFolders()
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
