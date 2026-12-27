pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons
import qs.Ui
import "UiConstants.js" as UiConstants

Column {
    id: root

    property var controller
    property Item keyboardCursor: null
    readonly property var keyboardRows: [[webUiButton, tuiButton, guiButton, rescanAllButton, settingsButton]]

    // Dim without its program, but still there for a click or Return, which
    // then say what is missing: the keyboard has no hover text.
    component AppButton: SharedWidgetTextButton {
        id: appButton
        required property string app
        height: Style.spacing.controlHeight
        tooltipText: root.controller.appHelp(app)
        bordered: true
        foreground: root.controller.appFound(app) ? root.controller.foreground : root.controller.dim
        fontFamily: root.controller.fontFamily
        fontSize: Style.font.body
        horizontalPadding: Style.space(6)
        verticalPadding: Style.space(4)
        hasCursor: root.keyboardCursor === appButton
        onHovered: function (hovered) {
            if (hovered)
                root.actionHovered(appButton);
        }
        onClicked: root.controller.startApp(app)
    }

    signal actionHovered(Item action)

    function activateRescanAll() {
        rescanAllButton.activate();
    }

    spacing: Style.space(12)

    PanelSeparator {
        foreground: root.controller.foreground
    }

    // Opening on the left, acting on the right.
    Item {
        width: parent.width
        height: Style.spacing.controlHeight

        Row {
            spacing: Style.space(6)

            SharedWidgetTextButton {
                id: webUiButton
                text: "Web UI"
                height: Style.spacing.controlHeight
                bordered: true
                foreground: root.controller.foreground
                fontFamily: root.controller.fontFamily
                fontSize: Style.font.body
                horizontalPadding: Style.space(6)
                verticalPadding: Style.space(4)
                canActivate: root.controller.syncthing !== null && root.controller.syncthing.online
                hasCursor: root.keyboardCursor === webUiButton
                onHovered: function (hovered) {
                    if (hovered)
                        root.actionHovered(webUiButton);
                }
                onClicked: root.controller.openWebUi()
            }

            AppButton {
                id: tuiButton
                app: "tui"
                text: "TUI"
            }

            AppButton {
                id: guiButton
                app: "gui"
                text: "GUI"
            }
        }

        Row {
            anchors.right: parent.right
            spacing: Style.space(6)

            SharedWidgetTextButton {
                id: rescanAllButton
                height: Style.spacing.controlHeight
                iconText: "󰑐"
                text: "Rescan all folders"
                busyText: "Rescanning..."
                tooltipText: "Rescan all folders for local changes."
                busy: root.controller.syncthing && root.controller.syncthing.folderMutationAction === "rescan-all"
                bordered: true
                foreground: root.controller.foreground
                busyForeground: root.controller.warning
                fontFamily: root.controller.fontFamily
                fontSize: Style.font.body
                iconSize: Style.font.body
                horizontalPadding: Style.space(5)
                verticalPadding: Style.space(4)
                canActivate: root.controller.syncthing && root.controller.syncthing.online && root.controller.rescannableFolderCount > 0 && !root.controller.syncthing.refreshing && !root.controller.syncthing.folderMutationBusy
                hasCursor: root.keyboardCursor === rescanAllButton
                onHovered: function (hovered) {
                    if (hovered)
                        root.actionHovered(rescanAllButton);
                }
                onClicked: root.controller.syncthing.rescanAllFolders()
            }

            SharedWidgetTooltipButton {
                id: settingsButton
                width: Style.spacing.controlHeight
                height: Style.spacing.controlHeight
                iconText: "\uf013"
                helpText: "Settings"
                bordered: true
                foreground: root.controller.foreground
                fontFamily: root.controller.fontFamily
                iconSize: Style.font.body
                enabled: root.controller.syncthing !== null
                hasCursor: root.keyboardCursor === settingsButton
                onHovered: function (hovered) {
                    if (hovered)
                        root.actionHovered(settingsButton);
                }
                onClicked: root.controller.openSettingsMenu()
            }
        }
    }
}
