pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../models/PanelModel.js" as PanelModel
import "../models/PanelNavigation.js" as PanelNavigation

KeyboardPanel {
    id: root

    property var controller
    // Forms and their lists may grow down to where the panel ends, not into a
    // bar there.
    readonly property real barBelow: barPos === "bottom" ? barThickness + gap : 0
    property alias addPathText: folderOverview.addPathText
    property alias addLabelText: folderOverview.addLabelText
    property alias addIdText: folderOverview.addIdText
    property alias selectedDeviceIds: folderOverview.selectedDeviceIds
    property alias pendingFolderValue: folderOverview.pendingFolderValue
    property string activeSection: "folders"
    property bool cursorActive: false
    property var cursorAction: null
    property int sectionCursorIndex: 0
    readonly property bool confirmationOpen: !!root.controller && (root.controller.folderConfirmOpen || root.controller.deviceConfirmOpen)
    onConfirmationOpenChanged: {
        // A mouse-selected dropdown otherwise keeps Return and navigation keys.
        if (confirmationOpen)
            focusPanel();
    }
    // Something lies over the panel's buttons.
    readonly property bool covered: confirmationOpen || !!root.controller && (root.controller.settingsMenuOpen || root.controller.appCommandOpen || root.controller.settingsMigrationOpen || root.controller.serviceStateDialogOpen)
    onCoveredChanged: hoverChoice.rest()
    // What in the panel needs the keyboard, or a click beside it.
    readonly property bool keyboardNeeded: !!root.controller && (confirmationOpen || root.controller.addOpen || root.controller.folderShareOpen || root.controller.settingsMenuOpen || root.controller.appCommandOpen || root.controller.removalConfirmOpen || root.controller.settingsMigrationOpen || root.controller.serviceStateDialogOpen) || folderOverview.popupOpen || folderOverview.childPopupOpen || remoteDevices.popupOpen || remoteDevices.addOpen || remoteDevices.acceptOpen || remoteDevices.foldersOpen
    readonly property bool stepAside: !!root.controller && root.controller.appStarted && !keyboardNeeded
    // Omarchy's own switch for this; an older panel may not have it.
    onStepAsideChanged: if ("yielding" in root)
        root["yielding"] = stepAside
    readonly property var controlRows: {
        var rows = header.keyboardRows.concat([[sectionTabs]]);
        rows = rows.concat(activeSection === "devices" ? remoteDevices.keyboardRows : folderOverview.keyboardRows);
        rows.push([moreButton]);
        rows = rows.concat(moreDetails.keyboardRows);
        rows = rows.concat(fixedActions.keyboardRows);
        return rows;
    }

    // The cursor starts below the header, which is there for going up.
    function firstKeyboardAction() {
        return PanelNavigation.first(controlRows.slice(header.keyboardRows.length), keyCatcher);
    }

    function resetKeyboardCursor() {
        cursorActive = false;
        cursorAction = null;
        sectionCursorIndex = activeSection === "devices" ? 1 : 0;
    }

    function ensureKeyboardCursor() {
        if (!cursorActive)
            return;
        if (!PanelNavigation.isAvailable(cursorAction, keyCatcher))
            cursorAction = firstKeyboardAction();
        if (!cursorAction)
            cursorActive = false;
    }

    function selectKeyboardAction(action) {
        if (!PanelNavigation.isAvailable(action, keyCatcher))
            return;
        cursorActive = true;
        cursorAction = action;
        scrollActionIntoView(action);
    }

    function moveKeyboardCursor(dx, dy) {
        if (cursorActive && cursorAction === sectionTabs && dx !== 0) {
            selectSection(dx > 0 ? "devices" : "folders");
            return;
        }
        if (!cursorActive) {
            cursorActive = true;
            cursorAction = firstKeyboardAction();
        } else
            cursorAction = PanelNavigation.move(controlRows, cursorAction, dx, dy, keyCatcher);
        if (!cursorAction)
            cursorActive = false;
        else
            scrollActionIntoView(cursorAction);
    }

    function activateKeyboardAction() {
        ensureKeyboardCursor();
        var action = cursorAction;
        if (!action)
            return;
        if (typeof action.activate === "function")
            action.activate();
        else if (typeof action.toggle === "function")
            action.toggle();
        else if (typeof action.clicked === "function")
            action.clicked();
    }

    function scrollActionIntoView(action) {
        if (!PanelNavigation.contains(action, content))
            return;
        Qt.callLater(function () {
            if (!action || !PanelNavigation.contains(action, content))
                return;
            var point = action.mapToItem(panelFlick.contentItem, 0, 0);
            var top = point.y;
            var bottom = top + action.height;
            var margin = Style.space(6);
            var maxY = Math.max(0, panelFlick.contentHeight - panelFlick.height);
            if (top < panelFlick.contentY + margin)
                panelFlick.contentY = Math.max(0, top - margin);
            else if (bottom > panelFlick.contentY + panelFlick.height - margin)
                panelFlick.contentY = Math.min(maxY, bottom + margin - panelFlick.height);
        });
    }

    function resetAddForm() {
        folderOverview.resetAddForm();
    }

    function closeTransientPopups() {
        folderOverview.closePopups();
        remoteDevices.closePopups();
    }

    function selectSection(section) {
        sectionCursorIndex = section === "devices" ? 1 : 0;
        if (section === activeSection)
            return;
        closeTransientPopups();
        activeSection = section;
        panelFlick.contentY = 0;
    }

    function focusAddPath() {
        folderOverview.focusAddPath();
    }

    function focusPanel() {
        keyCatcher.forceActiveFocus();
    }

    function scrollToMore() {
        moreDetails.forceLayout();
        content.forceLayout();
        panelFlick.contentY = Math.max(0, Math.min(moreButton.y, panelFlick.contentHeight - panelFlick.height));
    }

    function scrollToBottom() {
        moreDetails.forceLayout();
        content.forceLayout();
        panelFlick.contentY = Math.max(0, panelFlick.contentHeight - panelFlick.height);
    }

    function scrollToTop() {
        panelFlick.contentY = 0;
    }

    // The controller owns the draft and the fields edit it. An array counts as
    // changed on every write, so the two sides must not answer each other.
    onAddPathTextChanged: controller.addPathText = addPathText
    onAddLabelTextChanged: controller.addLabelText = addLabelText
    onAddIdTextChanged: controller.addIdText = addIdText
    onSelectedDeviceIdsChanged: {
        if (controller.selectedDeviceIds !== selectedDeviceIds)
            controller.selectedDeviceIds = selectedDeviceIds;
    }
    onPendingFolderValueChanged: controller.pendingFolderValue = pendingFolderValue

    property Connections controllerRequests: Connections {
        target: root.controller

        function onAddPathTextChanged() {
            root.addPathText = root.controller.addPathText;
        }

        function onAddLabelTextChanged() {
            root.addLabelText = root.controller.addLabelText;
        }

        function onAddIdTextChanged() {
            root.addIdText = root.controller.addIdText;
        }

        function onSelectedDeviceIdsChanged() {
            if (root.selectedDeviceIds !== root.controller.selectedDeviceIds)
                root.selectedDeviceIds = root.controller.selectedDeviceIds;
        }

        function onPendingFolderValueChanged() {
            root.pendingFolderValue = root.controller.pendingFolderValue;
        }

        function onFocusPanelRequested() {
            root.focusPanel();
        }

        function onFocusAddPathRequested() {
            root.focusAddPath();
        }

        function onResetAddFormRequested() {
            root.resetAddForm();
        }

        function onResetKeyboardCursorRequested() {
            root.resetKeyboardCursor();
        }

        function onCloseTransientPopupsRequested() {
            root.closeTransientPopups();
        }

        function onScrollToMoreRequested() {
            root.scrollToMore();
        }

        function onScrollToTopRequested() {
            root.scrollToTop();
        }
    }

    focusTarget: keyCatcher
    contentWidth: fittedContentWidth(Style.space(400))
    // The settings menu has no footer, so it leaves no room for one.
    readonly property real footerHeight: root.controller.settingsMenuOpen ? 0 : fixedActions.height + shortcutHint.implicitHeight + Style.space(24)
    contentHeight: root.controller.settingsMigrationOpen ? fittedContentHeight(Style.space(520), Style.space(560)) : fittedContentHeight(content.implicitHeight + footerHeight, root.controller.moreOpen ? (root.controller.hasProblems ? Style.space(760) : 0) : Style.space(560))

    PanelKeyCatcher {
        id: keyCatcher
        anchors.fill: parent
        blocked: !root.controller.folderConfirmOpen && (root.controller.addOpen || folderOverview.popupOpen || folderOverview.childPopupOpen || remoteDevices.popupOpen)
        onCloseRequested: {
            if (root.controller.settingsMigrationOpen) {
                root.controller.chooseSettingsPort(2);
            } else if (root.controller.serviceStateDialogOpen) {
                root.owner.close();
            } else if (root.controller.removalConfirmOpen) {
                root.controller.removalConfirmOpen = false;
            } else if (root.controller.appCommandOpen) {
                root.controller.closeAppCommand();
            } else if (root.controller.settingsMenuOpen) {
                root.controller.closeSettingsMenu();
            } else if (root.controller.folderConfirmOpen) {
                root.controller.declineFolderAction();
            } else if (root.controller.deviceConfirmOpen) {
                root.controller.cancelDeviceAction();
            } else if (root.controller.addOpen)
                root.controller.closeAddFolder();
            else
                root.owner.close();
        }
        onTabRequested: function (direction) {
            if (root.controller.settingsMigrationOpen) {
                migrationDialog.moveChoice(direction);
            } else if (root.controller.serviceStateDialogOpen) {
                serviceStateDialog.moveChoice(direction);
            } else if (root.controller.removalConfirmOpen) {
                removalDialog.selectedChoice = (removalDialog.selectedChoice + (direction > 0 ? 1 : 2)) % 3;
            } else if (root.controller.appCommandOpen) {
                appCommandDialog.selectedIndex = (appCommandDialog.selectedIndex + (direction > 0 ? 1 : 2)) % 3;
            } else if (root.controller.settingsMenuOpen) {
                root.controller.moveSettingsSelection(direction);
            } else if (root.controller.folderConfirmOpen) {
                folderConfirmDialog.selectedIndex = folderConfirmDialog.selectedIndex === 0 ? 1 : 0;
            } else if (root.controller.deviceConfirmOpen) {
                deviceConfirmDialog.selectedIndex = deviceConfirmDialog.selectedIndex === 0 ? 1 : 0;
            } else
                root.owner.switchPanel(direction);
        }
        onMoveRequested: function (dx, dy) {
            if (root.controller.settingsMigrationOpen && (dx !== 0 || dy !== 0)) {
                migrationDialog.moveChoice(dy || dx);
            } else if (root.controller.serviceStateDialogOpen && (dx !== 0 || dy !== 0)) {
                serviceStateDialog.selectedChoice = serviceStateDialog.selectedChoice === 0 ? 1 : 0;
            } else if (root.controller.removalConfirmOpen && dy !== 0) {
                removalDialog.selectedChoice = (removalDialog.selectedChoice + (dy > 0 ? 1 : 2)) % 3;
            } else if (root.controller.appCommandOpen && (dx !== 0 || dy !== 0)) {
                appCommandDialog.move(dy);
            } else if (root.controller.settingsMenuOpen && dy !== 0) {
                root.controller.moveSettingsSelection(dy);
            } else if (root.controller.folderConfirmOpen && (dx !== 0 || dy !== 0)) {
                folderConfirmDialog.selectedIndex = folderConfirmDialog.selectedIndex === 0 ? 1 : 0;
            } else if (root.controller.deviceConfirmOpen && (dx !== 0 || dy !== 0)) {
                deviceConfirmDialog.selectedIndex = deviceConfirmDialog.selectedIndex === 0 ? 1 : 0;
            } else if (!root.controller.addOpen && (dx !== 0 || dy !== 0)) {
                root.moveKeyboardCursor(dx, dy);
            }
        }
        onActivateRequested: {
            if (root.controller.settingsMigrationOpen) {
                migrationDialog.choose();
            } else if (root.controller.serviceStateDialogOpen) {
                serviceStateDialog.choose();
            } else if (root.controller.removalConfirmOpen) {
                removalDialog.choose();
            } else if (root.controller.appCommandOpen) {
                if (appCommandDialog.linkSelected)
                    root.controller.openAppPage();
                else if (appCommandDialog.confirming)
                    root.controller.copyAppCommand();
                else
                    root.controller.closeAppCommand();
            } else if (root.controller.settingsMenuOpen) {
                root.controller.activateSettingsSelection();
            } else if (root.controller.folderConfirmOpen) {
                if (folderConfirmDialog.confirming)
                    root.controller.confirmFolderAction();
                else
                    root.controller.declineFolderAction();
            } else if (root.controller.deviceConfirmOpen) {
                if (deviceConfirmDialog.confirming)
                    root.controller.confirmDeviceAction();
                else
                    root.controller.cancelDeviceAction();
            } else
                root.activateKeyboardAction();
        }
        onTextKey: function (text) {
            var key = text.toLowerCase();
            if (root.controller.settingsMigrationOpen) {
                if (key === "q")
                    root.controller.chooseSettingsPort(2);
                return;
            }
            if (root.controller.serviceStateDialogOpen) {
                if (key === "q")
                    root.owner.close();
                return;
            }
            if (root.controller.removalConfirmOpen) {
                if (key === "q")
                    root.controller.removalConfirmOpen = false;
                return;
            }
            if (root.controller.appCommandOpen) {
                if (key === "q")
                    root.controller.closeAppCommand();
                return;
            }
            if (root.controller.settingsMenuOpen) {
                if (key === "q")
                    root.controller.closeSettingsMenu();
                return;
            }
            if (root.controller.folderConfirmOpen)
                return;
            if (root.controller.deviceConfirmOpen)
                return;
            if (key === "r") {
                fixedActions.activateRescanAll();
            } else if (key === "w")
                root.controller.openWebUi();
            else if (key === "t")
                root.controller.startApp("tui");
            else if (key === "g")
                root.controller.startApp("gui");
            else if (key === "p")
                root.controller.toggleSyncing();
            else if (key === "s")
                root.controller.openSettingsMenu();
            else if (key === "q")
                root.owner.close();
        }

        SharedWidgetHoverChoice {
            id: hoverChoice
        }
    }

    // Side cards end on the inner edge of the panel's frame, so the card's
    // frame lies on the panel's and the seam is one frame wide, not two.
    Item {
        id: sideCardAnchor
        parent: keyCatcher
        x: -root.padding
        width: keyCatcher.width
    }

    Flickable {
        id: panelFlick
        parent: keyCatcher
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.rightMargin: interactive ? scrollBar.implicitWidth + Style.spacing.sm : 0
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.footerHeight
        anchors.left: parent.left
        contentWidth: width
        contentHeight: content.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height
        onMovementStarted: root.closeTransientPopups()
        ScrollBar.vertical: ScrollBar {
            id: scrollBar
            parent: keyCatcher
            anchors.top: panelFlick.top
            anchors.left: panelFlick.right
            anchors.leftMargin: Style.spacing.sm
            anchors.bottom: panelFlick.bottom
            policy: ScrollBar.AsNeeded
        }

        Column {
            id: content
            x: Style.spacing.hairline
            width: panelFlick.width - x
            spacing: Style.space(12)

            Header {
                id: header
                visible: !root.controller.settingsMenuOpen
                controller: root.controller
                syncthing: root.controller.syncthing
                foreground: root.controller.foreground
                urgent: root.controller.urgent
                warning: root.controller.warning
                success: root.controller.success
                fontFamily: root.controller.fontFamily
                keyboardCursor: root.cursorActive ? root.cursorAction : null
                onActionHovered: function (action) {
                    hoverChoice.offer(() => root.selectKeyboardAction(action));
                }
            }

            PanelSeparator {
                visible: !root.controller.settingsMenuOpen
                foreground: root.controller.foreground
            }

            Column {
                visible: !root.controller.settingsMenuOpen
                width: parent.width
                spacing: Style.space(8)

                ButtonGroup {
                    id: sectionTabs
                    options: [
                        { value: "folders", label: "FOLDERS (" + root.controller.folderRows.length + ")" },
                        { value: "devices", label: "DEVICES (" + remoteDevices.remoteRows.length + ")" }
                    ]
                    value: root.activeSection
                    foreground: root.controller.foreground
                    background: "transparent"
                    fontFamily: root.controller.fontFamily
                    fontSize: Style.font.caption
                    focusable: false
                    cursorIndex: root.cursorActive && root.cursorAction === sectionTabs ? root.sectionCursorIndex : -1
                    onChanged: function (value) {
                        root.selectSection(value);
                    }
                    onHovered: function (index, hovered) {
                        if (hovered)
                            hoverChoice.offer(() => {
                                root.sectionCursorIndex = index;
                                root.selectKeyboardAction(sectionTabs);
                            });
                    }
                }

                BodyTabFolders {
                    id: folderOverview
                    visible: root.activeSection === "folders"
                    cardAnchor: sideCardAnchor
                    controller: root.controller
                    syncthing: root.controller.syncthing
                    foreground: root.controller.foreground
                    dim: root.controller.dim
                    urgent: root.controller.urgent
                    warning: root.controller.warning
                    success: root.controller.success
                    syncColor: root.controller.syncActivityColor
                    fontFamily: root.controller.fontFamily
                    keyboardCursor: root.cursorActive ? root.cursorAction : null
                    onActionHovered: function (action) {
                        hoverChoice.offer(() => root.selectKeyboardAction(action));
                    }
                }

                BodyTabDevices {
                    id: remoteDevices
                    visible: root.activeSection === "devices"
                    cardAnchor: sideCardAnchor
                    width: parent.width
                    controller: root.controller
                    syncthing: root.controller.syncthing
                    foreground: root.controller.foreground
                    dim: root.controller.dim
                    urgent: root.controller.urgent
                    warning: root.controller.warning
                    success: root.controller.success
                    fontFamily: root.controller.fontFamily
                    keyboardCursor: root.cursorActive ? root.cursorAction : null
                    onActionHovered: function (action) {
                        hoverChoice.offer(() => root.selectKeyboardAction(action));
                    }
                }
            }

            Button {
                id: moreButton
                visible: !root.controller.settingsMenuOpen
                width: parent.width
                // Word first, chevron after, as in "show more" buttons: the frame
                // stays on the card's edge and the word on the card's text inset.
                text: root.controller.moreOpen ? "Less  \uf077" : "More  \uf078"
                leftAlign: true
                hasCursor: root.cursorActive && root.cursorAction === moreButton
                foreground: root.controller.foreground
                fontFamily: root.controller.fontFamily
                onHovered: function (hovered) {
                    if (hovered)
                        hoverChoice.offer(() => root.selectKeyboardAction(moreButton));
                }
                onClicked: {
                    root.controller.moreOpen = !root.controller.moreOpen;
                    if (root.controller.moreOpen)
                        Qt.callLater(root.scrollToBottom);
                }
            }

            BodyMore {
                id: moreDetails
                visible: !root.controller.settingsMenuOpen && root.controller.moreOpen
                controller: root.controller
                syncthing: root.controller.syncthing
                foreground: root.controller.foreground
                dim: root.controller.dim
                urgent: root.controller.urgent
                warning: root.controller.warning
                success: root.controller.success
                fontFamily: root.controller.fontFamily
                keyboardCursor: root.cursorActive ? root.cursorAction : null
                onActionHovered: function (action) {
                    hoverChoice.offer(() => root.selectKeyboardAction(action));
                }
            }

            SettingsMenu {
                visible: root.controller.settingsMenuOpen
                width: parent.width
                rows: root.controller.settingsRows
                selectedIndex: root.controller.settingsSelectedIndex
                fontFamily: root.controller.fontFamily
                onHighlightRequested: function (index) {
                    root.controller.settingsSelectedIndex = index;
                }
                onActivated: function (index) {
                    root.controller.settingsSelectedIndex = index;
                    root.controller.activateSettingsSelection();
                }
            }
        }
    }

    FooterActions {
        id: fixedActions
        parent: keyCatcher
        visible: !root.controller.settingsMenuOpen
        height: visible ? implicitHeight : 0
        anchors.right: parent.right
        anchors.bottom: shortcutHint.top
        anchors.bottomMargin: Style.space(12)
        anchors.left: parent.left
        controller: root.controller
        keyboardCursor: root.cursorActive ? root.cursorAction : null
        onActionHovered: function (action) {
            hoverChoice.offer(() => root.selectKeyboardAction(action));
        }
    }

    FooterShortcutHint {
        id: shortcutHint
        parent: keyCatcher
        z: root.controller.removalConfirmOpen ? 12 : 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        controller: root.controller
    }

    SharedDialogChoice {
        id: serviceStateDialog
        parent: keyCatcher
        anchors.fill: parent
        opened: root.controller.serviceStateDialogOpen
        busy: root.controller.syncthing ? root.controller.syncthing.serviceStateActionRunning : false
        message: root.controller.syncthing ? [root.controller.syncthing.serviceStateMessage, root.controller.syncthing.controlError, root.controller.syncthing.settingsError].filter(Boolean).join("\n\n") : ""
        choices: root.controller.syncthing ? [root.controller.syncthing.serviceStatePrimaryLabel, root.controller.syncthing.serviceStateSecondaryLabel] : []
        fontFamily: root.controller.fontFamily
        z: 12
        onActionRequested: function (index) {
            root.controller.chooseServiceStateAction(index);
        }
    }

    SharedDialogChoice {
        id: migrationDialog
        parent: keyCatcher
        anchors.fill: parent
        opened: root.controller.settingsMigrationOpen
        busy: root.controller.syncthing && root.controller.syncthing.settingsBusy
        message: root.controller.syncthing ? root.controller.syncthing.settingsMigrationMessage : ""
        choices: ["Auto-port", "Manual port", "Cancel"]
        choiceEnabled: [root.controller.syncthing && root.controller.syncthing.settingsCanAutoPort, true, true]
        initialChoice: choiceEnabled[0] ? 0 : 1
        busyText: "Preparing settings..."
        fontFamily: root.controller.fontFamily
        z: 13
        onActionRequested: function (index) {
            root.controller.chooseSettingsPort(index);
        }
    }

    SharedDialogConfirm {
        id: folderConfirmDialog
        parent: keyCatcher
        anchors.fill: parent
        opened: root.controller.folderConfirmOpen
        z: 10
        message: {
            if (root.controller.folderConfirmAction === "create")
                return "Create directory?\n\nCreate " + root.controller.folderCreationArgs.path + " and add the folder?";
            if (root.controller.folderConfirmAction === "dismiss-offer")
                return "Reject folder request for <b>" + PanelModel.escapeStyled(root.controller.folderConfirmLabel.slice(0, root.controller.folderConfirmLabel.length - root.controller.folderConfirmSource.length)) + "</b>" + PanelModel.escapeStyled(root.controller.folderConfirmSource) + "?<br><br>The folder is not added, and this device will not offer it again.";
            var folder = root.controller.folderById(root.controller.folderConfirmId);
            if (!folder)
                return "Change this folder?";
            if (root.controller.folderConfirmAction === "share-offer")
                return "Share the folder <b>" + PanelModel.escapeStyled(folder.label) + "</b> with " + PanelModel.escapeStyled(root.controller.folderConfirmLabel) + "?<br><br>Folder ID " + PanelModel.escapeStyled(folder.id) + " already exists here under folder label " + PanelModel.escapeStyled(folder.configuredLabel || folder.label) + ".";
            if (root.controller.folderConfirmAction === "link")
                return "Link the folder <b>" + PanelModel.escapeStyled(folder.label) + "</b>?<br><br>Syncthing will resume synchronization for this folder.<br>Folder ID: " + PanelModel.escapeStyled(folder.id);
            if (root.controller.folderConfirmAction === "unlink")
                return "Unlink the folder <b>" + PanelModel.escapeStyled(folder.label) + "</b>?<br><br>Syncthing will pause synchronization. Its configuration " + "and local files remain.<br>Folder ID: " + PanelModel.escapeStyled(folder.id);
            return "Forget the folder <b>" + PanelModel.escapeStyled(folder.label) + "</b>?<br><br>" + "This removes only its Syncthing configuration. The " + "directory and data files will not be deleted. " + (folder.markerName === ".stfolder" ? "Syncthing will also attempt to remove its internal " + ".stfolder marker. " : "") + "Rejoining the same remote folder requires this exact " + "Folder ID: " + PanelModel.escapeStyled(folder.id);
        }
        messageFormat: root.controller.folderConfirmAction === "create" ? Text.PlainText : Text.StyledText
        confirmText: ({
                "create": "Create and add",
                "dismiss-offer": "Reject request",
                "share-offer": "Share",
                "link": "Link",
                "unlink": "Unlink"
            })[root.controller.folderConfirmAction] || "Forget"
        cancelText: root.controller.folderConfirmAction === "dismiss-offer" ? "Keep request" : "Cancel"
        background: Commons.Color.popups.background
        foreground: Commons.Color.popups.text
        selectedText: root.controller.foreground
        fontFamily: root.controller.fontFamily
        onCanceled: root.controller.declineFolderAction()
        onConfirmed: root.controller.confirmFolderAction()
    }

    SharedDialogConfirm {
        id: deviceConfirmDialog
        implicitWidth: Style.space(root.controller.deviceConfirmAction === "remove" ? 320 : 390)
        parent: keyCatcher
        anchors.fill: parent
        opened: root.controller.deviceConfirmOpen
        z: 10
        message: root.controller.deviceConfirmAction === "dismiss" ? "Dismiss pending request from <b>" + PanelModel.escapeStyled(root.controller.deviceConfirmName) + "</b>?<br><br>" + "It can reappear if the device connects again." : "Remove <b>" + PanelModel.escapeStyled(root.controller.deviceConfirmName) + "</b> from this device?<br><br>Folder sharing with it will be " + "removed locally. Local folders and files remain.<br>" + "The other device is unchanged."
        messageFormat: Text.StyledText
        confirmText: root.controller.deviceConfirmAction === "dismiss" ? "Dismiss request" : "Remove device"
        cancelText: root.controller.deviceConfirmAction === "dismiss" ? "Keep request" : "Cancel"
        background: Commons.Color.popups.background
        foreground: Commons.Color.popups.text
        selectedText: root.controller.foreground
        fontFamily: root.controller.fontFamily
        onCanceled: root.controller.cancelDeviceAction()
        onConfirmed: root.controller.confirmDeviceAction()
    }

    SharedDialogConfirm {
        id: appCommandDialog
        parent: keyCatcher
        anchors.fill: parent
        opened: root.controller.appCommandOpen
        z: 11
        readonly property var shown: root.controller.appCommand
        message: shown ? shown.title + "\n\n" + shown.text + "\n\n" + shown.copy + "\n\nMore about it:" : ""
        link: shown ? shown.repository : ""
        cancelText: "Close"
        confirmText: shown ? shown.button : ""
        background: Commons.Color.popups.background
        foreground: Commons.Color.popups.text
        selectedText: root.controller.foreground
        fontFamily: root.controller.fontFamily
        onCanceled: root.controller.closeAppCommand()
        onConfirmed: root.controller.copyAppCommand()
        onLinkOpened: root.controller.openAppPage()
    }

    SettingsSelfRemovalDialog {
        id: removalDialog
        parent: keyCatcher
        anchors.fill: parent
        opened: root.controller.removalConfirmOpen
        busy: root.controller.syncthing ? root.controller.syncthing.settingsBusy : false
        error: root.controller.syncthing ? root.controller.syncthing.settingsError : ""
        fontFamily: root.controller.fontFamily
        z: 11
        onCanceled: root.controller.removalConfirmOpen = false
        onRemoveRequested: function (deletePluginSettings) {
            root.controller.requestSelfRemoval(deletePluginSettings);
        }
    }
}
