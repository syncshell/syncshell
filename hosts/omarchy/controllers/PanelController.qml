pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "../models/PanelModel.js" as PanelModel
import "../models/ThemePaletteModel.js" as ThemePaletteModel
import "../ui/UiConstants.js" as UiConstants
import "../../../shared/Paths.js" as Paths

QtObject {
    id: root

    property QtObject bar: null
    property var syncthing: null
    property bool opened: false

    // Declared first so that a finished action closes the form before the
    // bindings below show its notice.
    // Desktop messages appear behind the open panel.
    property Connections appConnections: Connections {
        target: root.apps

        function onStopped(message) {
            if (root.opened)
                root.appWarning = message;
        }
    }

    property Connections serviceConnections: Connections {
        target: root.syncthing

        function onFolderSortChanged() {
            root.applySavedFolderView();
        }

        function onFolderFiltersChanged() {
            root.applySavedFolderView();
        }

        function onFolderDirectoryRequired(args) {
            root.addSubmissionPending = false;
            root.newFolderId = "";
            if (!root.addOpen || !root.opened)
                return;
            root.folderCreationArgs = args;
            root.folderConfirmAction = "create";
            root.closeTransientPopupsRequested();
            root.focusPanelRequested();
        }

        function onFolderOfferExists(args) {
            root.addSubmissionPending = false;
            root.newFolderId = "";
            if (root.addOpen && root.opened) {
                root.closeTransientPopupsRequested();
                root.requestOfferShare(args.folderId, args.pendingDeviceId);
                root.focusPanelRequested();
            } else
                root.syncthing.setFolderError("Folder ID is already configured");
        }

        function onFolderIdSuggestionChanged() {
            if (root.addOpen && !root.addIdEdited && root.pendingFolderValue === "") {
                root.addIdText = root.syncthing.folderIdSuggestion;
            }
        }

        function onFolderMutationNoticeChanged() {
            if (root.addSubmissionPending && root.syncthing.folderMutationNotice !== "") {
                root.addOpen = false;
                root.addSubmissionPending = false;
                root.focusPanelRequested();
            }
        }

        function onFolderMutationErrorChanged() {
            if (root.syncthing.folderMutationError !== "") {
                root.addSubmissionPending = false;
                root.newFolderId = "";
            }
        }
    }

    readonly property color foreground: bar ? bar.foreground : Commons.Color.foreground
    readonly property color urgent: bar ? bar.urgent : Commons.Color.urgent
    readonly property color warning: syncthing ? syncthing.warning : ThemePaletteModel.DefaultYellow
    readonly property color success: syncthing ? syncthing.success : ThemePaletteModel.DefaultGreen
    readonly property color syncActivityColor: syncthing ? syncthing.syncActivityColor : ThemePaletteModel.DefaultCyan
    readonly property color dim: Qt.darker(foreground, 1.5)
    readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family
    readonly property string homePath: Quickshell.env("HOME")
    readonly property string folderPickerScript: Paths.localFilePath(Qt.resolvedUrl("../scripts/syncthing-folder-picker.sh"))
    readonly property bool folderPickerRunning: folderPickerProcess.running
    // A program was started from this panel. It stays on show then and leaves
    // the keyboard and the clicks beside it to the program, until it closes.
    property bool appStarted: false
    property string appWarning: ""
    readonly property var apps: syncthing ? syncthing.apps : null
    // The app whose command is on show, to install or to remove it.
    property string appCommandName: ""
    readonly property bool appCommandOpen: appCommandName !== ""
    readonly property var appCommand: {
        if (!appCommandOpen || !apps)
            return null;
        var app = apps.programs[appCommandName];
        var removes = apps.defaultFound(appCommandName);
        var command = removes ? apps.removal(appCommandName) : app.install;
        return {
            title: (removes ? "Remove " : "Install ") + app.title,
            text: command ? "Run this in a terminal:" : "Syncshell does not know how it was installed. The program is here:",
            copy: command || apps.files[app.command] || "",
            button: command ? "Copy command" : "Copy path",
            notice: command ? "Command copied. Run it in a terminal." : "Path copied.",
            repository: app.repository
        };
    }
    property bool moreOpen: false
    property bool settingsMenuOpen: false
    property bool removalConfirmOpen: false
    property int settingsSelectedIndex: 0
    readonly property var settingsRows: {
        var rows = [
            {
                id: "file",
                title: "Open settings file",
                description: "Edit icon and Web UI preferences"
            },
            {
                id: "removal",
                title: "Cleanly remove Syncthing plugin",
                description: "Optionally delete plugin settings",
                dangerous: true
            }
        ];
        ["tui", "gui"].forEach(function (name, index) {
            if (!apps)
                return;
            var installed = apps.defaultFound(name);
            rows.push({
                id: name,
                title: (installed ? "Remove " : "Install ") + apps.programs[name].title,
                description: "Show the command to copy",
                separatorBefore: index === 0
            });
        });
        rows.push({
            id: "back",
            title: "Back [q/Esc]",
            description: "Return to Syncthing",
            separatorBefore: true
        });
        return rows;
    }
    property bool addOpen: false
    // The add form's draft; the popup keeps it equal to the form's fields.
    property string addPathText: ""
    property string addLabelText: ""
    property string addIdText: ""
    property var selectedDeviceIds: []
    property string pendingFolderValue: ""
    property bool addIdEdited: false
    property bool addLabelFromOffer: false
    property bool addSubmissionPending: false
    property bool folderShareOpen: false
    property bool preserveStateForFolderPicker: false
    property string currentFolderId: ""
    // Being added; chosen once it is in the list, as it may be refused.
    property string newFolderId: ""
    property bool folderShowReady: true
    property bool folderShowActive: true
    property bool folderShowErrors: true
    property bool folderShowPaused: true
    property bool folderShowUnknown: true
    property string folderSortMode: "name"
    // A view changed here is saved when its menu or the panel closes; until
    // then a settings reload must not undo it.
    property bool folderViewDirty: false
    property bool applyingSavedFolderView: false
    property string selectedPendingOffer: ""
    property string folderConfirmAction: ""
    property string folderConfirmId: ""
    property string folderConfirmDeviceId: ""
    property string folderConfirmLabel: ""
    // The label's suffix, "(by Phone)": the question sets only the name in bold.
    property string folderConfirmSource: ""
    property var folderCreationArgs: null
    readonly property bool folderConfirmOpen: folderConfirmAction !== ""
    property string deviceConfirmAction: ""
    property string deviceConfirmId: ""
    property string deviceConfirmName: ""
    readonly property bool deviceConfirmOpen: deviceConfirmAction !== ""
    property string folderPickerOutput: ""
    property string folderPickerError: ""
    property string displayedNotice: ""
    property bool noticeShown: false
    readonly property var folderRows: buildFolderRows()
    readonly property var currentFolderRow: folderById(currentFolderId)
    readonly property var pendingOfferRows: pendingOfferOptions()
    readonly property double trackedBytes: folderTotal("globalBytes")
    readonly property int trackedFiles: folderTotal("globalFiles")
    readonly property int scanningFolderCount: folderStateCount("scanning")
    readonly property int pausedFolderCount: folderStateCount("paused")
    readonly property int rescannableFolderCount: Math.max(0, folderRows.length - pausedFolderCount)
    readonly property bool rescanMutationBusy: syncthing && syncthing.folderMutationBusy && (syncthing.folderMutationAction === "rescan" || syncthing.folderMutationAction === "rescan-all")
    readonly property bool syncInProgress: syncthing ? syncthing.syncingFolderCount > 0 || syncthing.syncingFiles.length > 0 || rescanMutationBusy : false
    readonly property bool busy: syncthing ? syncthing.refreshing || syncInProgress : false
    readonly property bool hasProblems: syncthing ? syncthing.folderProblemCount > 0 : false
    readonly property string iconVariant: {
        if (!syncthing || !syncthing.canUseRuntime || syncthing.phase.indexOf("core-") === 0)
            return "notify";
        if (syncthing.serviceAvailable && !syncthing.serviceActive)
            return "pause";
        // A folder that waits for the user is not an error, but it does not
        // resolve by itself either, so it is shown before activity.
        if (syncthing.phase === "error" || hasProblems || syncthing.outOfSyncFolderCount > 0)
            return "notify";
        if (busy || syncthing.phase === "starting")
            return "sync";
        return "default";
    }
    readonly property bool themedIcon: !syncthing || syncthing.iconStyle === "themed"
    readonly property url syncthingIconSource: Qt.resolvedUrl("../../../assets/status-" + iconVariant + ".svg")
    readonly property url themedIconSource: Qt.resolvedUrl("../../../assets/mono/status-" + iconVariant + ".svg")
    readonly property string tooltip: {
        if (!syncthing)
            return "Syncthing unavailable";
        if (iconVariant === "sync" && syncInProgress) {
            return "Syncthing: Sync in progress...";
        }
        return "Syncthing: " + syncthing.summaryText;
    }
    readonly property string toggleHint: syncthing && syncthing.serviceActive ? "Stop syncing" : "Start syncing"
    readonly property bool managedStop: syncthing && syncthing.serviceAvailable && !syncthing.serviceActive
    readonly property string visibleError: {
        if (folderPickerError)
            return folderPickerError;
        if (!syncthing)
            return "";
        var quiet = (managedStop || syncthing.serviceActionRunning) && syncthing.phase.indexOf("core-") !== 0;
        return syncthing.folderMutationError || syncthing.packageError || syncthing.settingsError || syncthing.controlError || ((quiet || syncthing.installationState === "missing") ? "" : syncthing.lastError) || "";
    }
    readonly property string visibleNotice: syncthing ? syncthing.folderMutationNotice || syncthing.settingsNotice : ""
    readonly property int visibleNoticeDurationMs: syncthing && syncthing.folderMutationNotice !== "" ? syncthing.folderMutationNoticeVisibleMs : UiConstants.NOTICE_VISIBLE_MS
    readonly property string visibleWarning: {
        if (syncthing && syncthing.installationState === "missing")
            return "Syncthing is not installed. Open More to install it.";
        if (managedStop || syncthing && syncthing.phase === "starting")
            return syncthing.summaryText;
        return syncthing ? syncthing.recoveryWarning || syncthing.serviceStateWarning : "";
    }
    readonly property bool serviceStateDialogOpen: syncthing && syncthing.serviceStateDrift
    readonly property bool settingsMigrationOpen: syncthing && syncthing.settingsMigrationOpen

    onSettingsMigrationOpenChanged: {
        if (settingsMigrationOpen) {
            closeTransientViews();
            settingsMenuOpen = false;
            openRequested();
        }
    }
    readonly property string visibleSyncActivity: syncthing ? syncthing.syncActivity : ""
    readonly property string visibleSyncDots: syncthing ? syncthing.syncActivityDots : ""
    readonly property string visibleSyncAction: syncthing ? syncthing.syncActivityAction : ""
    readonly property string visibleSyncDetail: syncthing ? syncthing.syncActivityDetail : ""
    readonly property string localDeviceName: PanelModel.localDeviceName(syncthing, Quickshell.env("HOSTNAME"))

    signal openRequested
    signal closeRequested
    signal focusPanelRequested
    signal focusAddPathRequested
    signal resetAddFormRequested
    signal resetKeyboardCursorRequested
    signal closeTransientPopupsRequested
    signal scrollToMoreRequested
    signal scrollToTopRequested

    function showNotice(message, visibleMs) {
        displayedNotice = message;
        noticeShown = true;
        noticeFadeTimer.stop();
        noticeDisplayTimer.interval = Number(visibleMs) > 0 ? Math.round(Number(visibleMs)) : UiConstants.NOTICE_VISIBLE_MS;
        noticeDisplayTimer.restart();
    }

    function chooseServiceStateAction(index) {
        if (syncthing)
            syncthing.chooseServiceStateAction(index);
    }

    function buildFolderRows() {
        return PanelModel.buildFolderRows(syncthing, homePath);
    }

    function folderTotal(key) {
        return PanelModel.total(folderRows, key);
    }

    function folderStateCount(key) {
        return PanelModel.stateCount(folderRows, key);
    }

    function formatCount(value) {
        return PanelModel.formatCount(value);
    }

    function fileCount(value) {
        return PanelModel.fileCount(value);
    }

    function formatBytes(value) {
        return PanelModel.formatBytes(value);
    }

    function folderErrorText(folder) {
        return PanelModel.folderErrorText(folder);
    }

    function showFolderErrors(folderId) {
        currentFolderId = folderId;
        moreOpen = !moreOpen;
        if (moreOpen) {
            Qt.callLater(function () {
                scrollToMoreRequested();
            });
        }
    }

    function scrollToTop() {
        scrollToTopRequested();
    }

    function toggleFolderSharing() {
        var opening = !folderShareOpen;
        if (opening && addOpen)
            closeAddFolder();
        folderShareOpen = opening;
    }

    function folderMeta(folder) {
        return PanelModel.folderMeta(folder, folderRescanning(folder));
    }

    function folderState(folder) {
        if (syncthing && !syncthing.online)
            return "UNKNOWN";
        return PanelModel.folderState(folder, syncthing ? syncthing.recentlyLinkedFolderId : "", folderHasActivity(folder), folderRescanning(folder));
    }

    function folderStateColor(folder) {
        var state = folderState(folder);
        if (state === "UNLINKED")
            return warning;
        if (state === "SCANNING")
            return warning;
        if (state === "SCAN+SYNC")
            return warning;
        if (state === "SYNCING")
            return warning;
        if (state === "OUT OF SYNC" || state === "WAITING")
            return warning;
        if (state === "UNKNOWN")
            return Commons.Color.muted;
        if (state === "ERROR")
            return urgent;
        return success;
    }

    function folderHasActivity(folder) {
        return folder && syncthing && visibleSyncActivity !== "" && syncthing.syncActivityFolderId === folder.id;
    }

    function folderRescanning(folder) {
        if (!folder || !syncthing || folder.paused)
            return false;
        if (!syncthing.folderMutationBusy)
            return false;
        if (syncthing.folderMutationAction === "rescan" && syncthing.folderMutationId === String(folder.id || ""))
            return true;
        if (syncthing.folderMutationAction !== "rescan-all")
            return false;
        if (folder.scanning)
            return true;
        return scanningFolderCount === 0;
    }

    function currentFolder() {
        return currentFolderRow;
    }

    function folderById(folderId) {
        return PanelModel.folderById(folderRows, folderId);
    }

    function ensureCurrentFolder() {
        if (newFolderId && folderById(newFolderId)) {
            currentFolderId = newFolderId;
            newFolderId = "";
        }
        if (folderById(currentFolderId))
            return;
        currentFolderId = folderRows.length > 0 ? folderRows[0].id : "";
    }

    function folderOptions() {
        return PanelModel.folderOptions(folderRows, homePath);
    }

    function folderDisplayLabel(folderId) {
        var options = folderOptions();
        for (let i = 0; i < options.length; i++) {
            if (options[i].value === folderId)
                return options[i].label;
        }
        var folder = folderById(folderId);
        return folder ? folder.label : "";
    }

    function folderGroupVisible(group) {
        if (group === "ready")
            return folderShowReady;
        if (group === "active")
            return folderShowActive;
        if (group === "errors")
            return folderShowErrors;
        if (group === "paused")
            return folderShowPaused;
        if (group === "unknown")
            return folderShowUnknown;
        return true;
    }

    function setFolderGroupVisible(group, visible) {
        if (group === "ready")
            folderShowReady = visible;
        else if (group === "active")
            folderShowActive = visible;
        else if (group === "errors")
            folderShowErrors = visible;
        else if (group === "paused")
            folderShowPaused = visible;
        else if (group === "unknown")
            folderShowUnknown = visible;
    }

    function setAllFolderGroups(visible) {
        folderShowReady = visible;
        folderShowActive = visible;
        folderShowErrors = visible;
        folderShowPaused = visible;
        folderShowUnknown = visible;
    }

    function resetFolderView() {
        setAllFolderGroups(true);
        folderSortMode = "name";
    }

    function shownFolderGroups() {
        var shown = [];
        if (folderShowReady)
            shown.push("ready");
        if (folderShowActive)
            shown.push("active");
        if (folderShowErrors)
            shown.push("errors");
        if (folderShowPaused)
            shown.push("paused");
        if (folderShowUnknown)
            shown.push("unknown");
        return shown;
    }

    function applySavedFolderView() {
        if (!syncthing || folderViewDirty)
            return;
        var groups = syncthing.folderFilters || [];
        applyingSavedFolderView = true;
        folderSortMode = syncthing.folderSort === "active-first" ? "active" : syncthing.folderSort === "errors-first" ? "errors" : "name";
        folderShowReady = groups.indexOf("ready") >= 0;
        folderShowActive = groups.indexOf("active") >= 0;
        folderShowErrors = groups.indexOf("errors") >= 0;
        folderShowPaused = groups.indexOf("paused") >= 0;
        folderShowUnknown = groups.indexOf("unknown") >= 0;
        applyingSavedFolderView = false;
    }

    function persistFolderView() {
        if (!syncthing || !folderViewDirty)
            return;
        var sort = folderSortMode === "active" ? "active-first" : folderSortMode === "errors" ? "errors-first" : "name";
        if (syncthing.setFolderView(sort, shownFolderGroups()))
            folderViewDirty = false;
    }

    function markFolderViewChanged() {
        if (!applyingSavedFolderView)
            folderViewDirty = true;
    }

    onFolderSortModeChanged: markFolderViewChanged()
    onFolderShowReadyChanged: markFolderViewChanged()
    onFolderShowActiveChanged: markFolderViewChanged()
    onFolderShowErrorsChanged: markFolderViewChanged()
    onFolderShowPausedChanged: markFolderViewChanged()
    onFolderShowUnknownChanged: markFolderViewChanged()

    function folderViewOptions() {
        var labels = folderOptions();
        var options = [];
        for (let i = 0; i < labels.length; i++) {
            let folder = folderById(labels[i].value);
            let state = folderState(folder);
            let group = PanelModel.folderStateGroup(state);
            if (!folderGroupVisible(group))
                continue;
            options.push({
                value: labels[i].value,
                label: labels[i].label,
                state: state,
                group: group,
                statusVisible: true,
                statusColor: folderStateColor(folder),
                statusHelpText: PanelModel.folderStateHelpText(state)
            });
        }
        return PanelModel.sortFolderOptions(options, folderSortMode);
    }

    function deviceOptions() {
        return PanelModel.deviceOptions(syncthing);
    }

    function remoteDeviceRows() {
        return PanelModel.remoteDeviceRows(syncthing);
    }

    function pendingDeviceRows() {
        return PanelModel.pendingDeviceRows(syncthing);
    }

    function nearbyDeviceOptions() {
        return PanelModel.nearbyDeviceOptions(syncthing);
    }

    function requestPendingDeviceDismiss(device) {
        if (!device || !syncthing || syncthing.folderMutationBusy)
            return;
        deviceConfirmId = String(device.id || "");
        deviceConfirmName = String(device.name || "") || PanelModel.shortDeviceId(device.id);
        deviceConfirmAction = "dismiss";
    }

    function requestDeviceRemoval(device) {
        if (!device || !syncthing || syncthing.folderMutationBusy)
            return;
        deviceConfirmId = String(device.id || "");
        deviceConfirmName = String(device.name || "") || PanelModel.shortDeviceId(device.id);
        deviceConfirmAction = "remove";
    }

    function confirmDeviceAction() {
        var action = deviceConfirmAction;
        var id = deviceConfirmId;
        var name = deviceConfirmName;
        cancelDeviceAction();
        if (!syncthing)
            return;
        if (action === "dismiss")
            syncthing.dismissPendingDevice(id, name);
        else if (action === "remove")
            syncthing.removeDevice(id, name);
    }

    function cancelDeviceAction() {
        deviceConfirmAction = "";
        deviceConfirmId = "";
        deviceConfirmName = "";
    }

    function pendingOfferOptions() {
        return PanelModel.pendingOfferOptions(syncthing);
    }

    function ensurePendingOfferSelection() {
        for (let i = 0; i < pendingOfferRows.length; i++) {
            if (pendingOfferRows[i].value === selectedPendingOffer)
                return;
        }
        selectedPendingOffer = pendingOfferRows.length > 0 ? pendingOfferRows[0].value : "";
    }

    function encryptedPendingOfferCount() {
        return PanelModel.encryptedPendingOfferCount(syncthing);
    }

    function pathLabel(path) {
        return PanelModel.pathLabel(path);
    }

    function openAddFolder() {
        if (!syncthing || !syncthing.online || syncthing.folderMutationBusy)
            return;
        syncthing.clearFolderMutationMessage();
        addOpen = true;
        addIdEdited = false;
        addLabelFromOffer = false;
        addSubmissionPending = false;
        folderShareOpen = false;
        resetAddFormRequested();
        syncthing.requestFolderIdSuggestion();
        Qt.callLater(function () {
            focusAddPathRequested();
        });
    }

    function closeAddFolder() {
        if (syncthing && syncthing.folderMutationBusy && syncthing.folderMutationAction === "add")
            return;
        addOpen = false;
        folderShareOpen = false;
        addSubmissionPending = false;
        focusPanelRequested();
    }

    function resetTransientState() {
        moreOpen = false;
        settingsMenuOpen = false;
        removalConfirmOpen = false;
        appCommandName = "";
        addOpen = false;
        addIdEdited = false;
        addLabelFromOffer = false;
        addSubmissionPending = false;
        cancelFolderAction();
        cancelDeviceAction();
        folderPickerError = "";
        closeTransientPopupsRequested();
    }

    function applyPendingFolder(value) {
        var selected = String(value || "");
        selectedDeviceIds = [];
        if (!selected) {
            addIdEdited = false;
            addIdText = "";
            if (addLabelFromOffer)
                addLabelText = "";
            addLabelFromOffer = false;
            if (syncthing)
                syncthing.requestFolderIdSuggestion();
            return;
        }
        var choice;
        try {
            choice = JSON.parse(selected);
        } catch (error) {
            return;
        }
        if (!(choice instanceof Array) || choice.length !== 2)
            return;
        var id = String(choice[0] || "");
        var deviceId = String(choice[1] || "");
        var pending = syncthing && syncthing.pendingFolders ? syncthing.pendingFolders[id] || ({}) : ({});
        var offeredBy = pending.offeredBy || ({});
        var offer = offeredBy[deviceId] || ({});
        addIdEdited = true;
        addIdText = id;
        addLabelText = String(offer.label || id);
        addLabelFromOffer = true;
        selectedDeviceIds = deviceId ? [deviceId] : [];
    }

    function pendingOfferRow(value) {
        for (let i = 0; i < pendingOfferRows.length; i++) {
            if (pendingOfferRows[i].value === value)
                return pendingOfferRows[i];
        }
        return null;
    }

    // The Add form cannot accept an offer for a folder that is already here:
    // ask to share that folder with the offering device instead.
    function requestOfferShare(folderId, deviceId) {
        if (!syncthing || syncthing.folderMutationBusy)
            return;
        if (!folderById(folderId)) {
            syncthing.setFolderError("Folder ID is already configured");
            return;
        }
        syncthing.clearFolderMutationMessage();
        folderConfirmId = String(folderId);
        folderConfirmDeviceId = String(deviceId);
        folderConfirmLabel = PanelModel.deviceName(syncthing.devices || [], deviceId);
        folderConfirmAction = "share-offer";
    }

    function acceptPendingFolderOffer(value) {
        var selected = String(value || "");
        if (!selected)
            return;
        var row = pendingOfferRow(selected);
        if (row && row.existing) {
            let choice = JSON.parse(selected);
            requestOfferShare(choice[0], choice[1]);
            return;
        }
        openAddFolder();
        if (!addOpen)
            return;
        pendingFolderValue = selected;
        applyPendingFolder(selected);
        Qt.callLater(function () {
            focusAddPathRequested();
        });
    }

    function requestPendingFolderDismiss(value) {
        var selected = String(value || "");
        if (!selected || !syncthing || syncthing.folderMutationBusy)
            return;
        var choice;
        try {
            choice = JSON.parse(selected);
        } catch (error) {
            return;
        }
        if (!(choice instanceof Array) || choice.length !== 2)
            return;
        folderConfirmId = String(choice[0] || "");
        folderConfirmDeviceId = String(choice[1] || "");
        folderConfirmLabel = folderConfirmId;
        folderConfirmSource = "";
        for (let i = 0; i < pendingOfferRows.length; i++) {
            if (pendingOfferRows[i].value === selected) {
                folderConfirmSource = pendingOfferRows[i].trailingText ? " " + pendingOfferRows[i].trailingText : "";
                folderConfirmLabel = pendingOfferRows[i].label + folderConfirmSource;
                break;
            }
        }
        if (folderConfirmId && folderConfirmDeviceId)
            folderConfirmAction = "dismiss-offer";
    }

    function selectedPendingDeviceId() {
        var value = String(pendingFolderValue || "");
        if (!value)
            return "";
        try {
            let choice = JSON.parse(value);
            if (!(choice instanceof Array) || choice.length !== 2)
                return "";
            let deviceId = String(choice[1] || "");
            return selectedDeviceIds.indexOf(deviceId) >= 0 ? deviceId : "";
        } catch (error) {
            return "";
        }
    }

    function submitAddFolder() {
        if (!syncthing || !syncthing.online || syncthing.folderMutationBusy)
            return;
        // Return in a field skips the disabled button, and an empty path
        // would resolve to the home directory.
        if (!String(addPathText || "").trim() || !String(addIdText || "").trim())
            return;
        var label = String(addLabelText || "").trim();
        if (!label)
            label = pathLabel(addPathText);
        addSubmissionPending = syncthing.addFolder(String(addPathText || "").trim(), label, addIdText, selectedDeviceIds, selectedPendingDeviceId());
        newFolderId = addSubmissionPending ? String(addIdText || "").trim() : "";
    }

    function requestForget(folder) {
        if (!folder || !folder.paused || !syncthing || syncthing.folderMutationBusy)
            return;
        currentFolderId = folder.id;
        folderConfirmId = folder.id;
        folderConfirmAction = "forget";
    }

    function requestFolderLinkChange(folder, linked) {
        if (!folder || !syncthing || syncthing.folderMutationBusy)
            return;
        currentFolderId = folder.id;
        folderConfirmId = folder.id;
        folderConfirmAction = linked ? "link" : "unlink";
    }

    function confirmFolderAction() {
        var action = folderConfirmAction;
        var id = folderConfirmId;
        var deviceId = folderConfirmDeviceId;
        var label = folderConfirmLabel;
        var creation = folderCreationArgs;
        cancelFolderAction();
        if (!syncthing)
            return;
        if (action === "create" && creation) {
            addSubmissionPending = syncthing.addFolder(creation.path, creation.label, creation.folderId, creation.deviceIds, creation.pendingDeviceId, true);
            newFolderId = addSubmissionPending ? String(creation.folderId || "").trim() : "";
        } else if (action === "dismiss-offer")
            syncthing.dismissPendingFolder(id, deviceId, label);
        else if (action === "share-offer") {
            addOpen = false;
            currentFolderId = id;
            syncthing.shareFolderWithOffer(id, deviceId);
        } else if (action === "forget")
            syncthing.forgetFolder(id);
        else
            syncthing.setFolderLinked(id, action === "link");
    }

    // The user declined. cancelFolderAction also runs when the panel drops a
    // dialog itself, which must stay silent.
    function declineFolderAction() {
        var declinedOffer = folderConfirmAction === "share-offer";
        cancelFolderAction();
        if (declinedOffer && syncthing)
            syncthing.setFolderError("Folder ID is already configured");
    }

    function cancelFolderAction() {
        folderConfirmAction = "";
        folderConfirmId = "";
        folderConfirmDeviceId = "";
        folderConfirmLabel = "";
        folderCreationArgs = null;
    }

    function startApp(name) {
        if (!apps)
            return;
        apps.start(name, function (found) {
            appStarted = appStarted || found;
            appWarning = "";
            // What is only missing can be installed right here.
            if (!found && apps.isDefault(name))
                appCommandName = name;
            else
                appWarning = appHelp(name);
        });
    }

    function appFound(name) {
        return !apps || apps.found(name);
    }

    function appHelp(name) {
        return apps ? apps.help(name) : "";
    }

    function copyAppCommand() {
        var shown = appCommand;
        Quickshell.execDetached(["wl-copy", "--", shown.copy]);
        // The notice is part of the main view.
        closeSettingsMenu();
        showNotice(shown.notice);
    }

    function closeAppCommand() {
        appCommandName = "";
    }

    function openWebUi() {
        if (syncthing && syncthing.online)
            syncthing.openWebUi();
    }

    function openDeviceInWebUi() {
        if (syncthing && syncthing.online)
            syncthing.openWebUi();
    }

    function openSettingsMenu() {
        closeTransientViews();
        settingsSelectedIndex = 0;
        settingsMenuOpen = true;
        Qt.callLater(function () {
            focusPanelRequested();
        });
    }

    function chooseSettingsPort(index) {
        if (!syncthing)
            return;
        if (index === 0)
            syncthing.autoPortSettings();
        else if (index === 1)
            syncthing.manualPortSettings();
        else
            syncthing.cancelSettingsMigration();
    }

    function closeSettingsMenu() {
        removalConfirmOpen = false;
        appCommandName = "";
        settingsMenuOpen = false;
        focusPanelRequested();
    }

    function closeTransientViews() {
        moreOpen = false;
        addOpen = false;
        cancelFolderAction();
        closeTransientPopupsRequested();
    }

    function moveSettingsSelection(offset) {
        settingsSelectedIndex = (settingsSelectedIndex + (offset > 0 ? 1 : settingsRows.length - 1)) % settingsRows.length;
    }

    function activateSettingsSelection() {
        var row = settingsRows[settingsSelectedIndex].id;
        if (row === "file") {
            settingsMenuOpen = false;
            if (syncthing)
                syncthing.openSettings();
        } else if (row === "removal") {
            removalConfirmOpen = true;
        } else if (row === "back") {
            closeSettingsMenu();
        } else
            appCommandName = row;
    }

    function requestSelfRemoval(deletePluginSettings) {
        if (!syncthing)
            return;
        syncthing.requestSelfRemoval(deletePluginSettings);
    }

    function openFolder(folder) {
        var path = Paths.resolveFolderPath(folder ? folder.path : "", homePath);
        if (!path)
            return;
        Quickshell.execDetached(["uwsm-app", "--", "xdg-open", path]);
    }

    function browseForFolder() {
        if (folderPickerProcess.running)
            return;
        folderPickerOutput = "";
        folderPickerError = "";
        folderPickerProcess.command = ["bash", folderPickerScript];
        preserveStateForFolderPicker = true;
        closeRequested();
        folderPickerProcess.running = true;
    }

    function toggleSyncing() {
        if (syncthing && syncthing.canControlService && !syncthing.serviceActionRunning)
            syncthing.toggleService();
    }

    function installationAction() {
        if (syncthing && syncthing.installationState === "missing") {
            syncthing.installSyncthing();
        }
    }

    function openAppPage() {
        if (appCommand)
            Qt.openUrlExternally(appCommand.repository);
    }

    function openSyncthingPackageDocumentation() {
        Qt.openUrlExternally("https://omarchy.org/manual/other-packages/");
    }

    onFolderRowsChanged: ensureCurrentFolder()
    onPendingOfferRowsChanged: ensurePendingOfferSelection()
    onVisibleNoticeChanged: {
        if (visibleNotice !== "") {
            showNotice(visibleNotice, visibleNoticeDurationMs);
        } else if (displayedNotice !== "") {
            noticeDisplayTimer.stop();
            noticeShown = false;
            noticeFadeTimer.restart();
        }
    }
    onOpenedChanged: {
        if (opened) {
            appWarning = "";
            if (apps)
                apps.check();
            if (syncthing) {
                syncthing.recheckSettings();
                syncthing.refresh();
            }
            ensureCurrentFolder();
            resetKeyboardCursorRequested();
            scrollToTopRequested();
            Qt.callLater(function () {
                focusPanelRequested();
            });
        } else {
            appStarted = false;
            persistFolderView();
        }
        if (!opened && !preserveStateForFolderPicker) {
            if (settingsMigrationOpen)
                syncthing.cancelSettingsMigration();
            resetTransientState();
        }
    }

    property Timer noticeDisplayTimer: Timer {
        interval: UiConstants.NOTICE_VISIBLE_MS
        repeat: false
        onTriggered: {
            root.noticeShown = false;
            root.noticeFadeTimer.restart();
        }
    }

    property Timer noticeFadeTimer: Timer {
        interval: UiConstants.NOTICE_FADE_MS
        repeat: false
        onTriggered: {
            if (root.noticeShown)
                return;
            var expired = root.displayedNotice;
            root.displayedNotice = "";
            if (root.syncthing && root.syncthing.folderMutationNotice === expired) {
                root.syncthing.clearFolderMutationNotice();
            }
            if (root.syncthing && root.syncthing.settingsNotice === expired) {
                root.syncthing.clearSettingsNotice();
            }
        }
    }

    property Process folderPickerProcess: Process {
        command: []

        stdout: StdioCollector {
            id: folderPickerStdout
            waitForEnd: true
            onStreamFinished: root.folderPickerOutput = text
        }

        onExited: function (exitCode, exitStatus) {
            var selected = String(root.folderPickerOutput || folderPickerStdout.text || "").trim();
            if (exitCode === 0 && selected) {
                let path = Paths.localFilePath(selected);
                root.addPathText = path;
                if (!root.addLabelText)
                    root.addLabelText = root.pathLabel(path);
            } else if (exitCode !== 0) {
                root.folderPickerError = "Folder chooser failed; enter the path manually.";
            }
            Qt.callLater(function () {
                root.preserveStateForFolderPicker = false;
                root.openRequested();
                if (root.addOpen) {
                    Qt.callLater(function () {
                        root.focusAddPathRequested();
                    });
                }
            });
        }
    }
}
