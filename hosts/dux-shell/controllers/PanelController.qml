import QtQuick
import "../models/PanelModel.js" as Model

QtObject {
    id: root

    property var service: null
    property string tab: "folders"
    property string folderSearch: ""
    property string deviceSearch: ""
    property string selectedFolderId: ""
    property string selectedDeviceId: ""
    property var groups: ["ready", "active", "errors", "paused", "unknown"]
    property string sort: "name"
    property bool moreOpen: false
    property string form: ""
    property var draft: ({})
    property var originalShareIds: []
    property var confirmation: null
    property bool submitting: false
    property string pendingAction: ""
    property var submittedDraft: null
    property string error: ""
    property bool idSuggestionPending: false
    property var returnFocus: null
    signal noticeRequested(string text, int duration)

    function showNotice(text, duration) {
        noticeRequested(String(text || ""), duration || 5000);
    }

    readonly property var folder: service ? service.folder(selectedFolderId) : null
    readonly property var device: service ? service.device(selectedDeviceId) : null
    readonly property bool fresh: !!service && service.online && service.connection.fresh === true
    readonly property var folderOptions: Model.folderOptions(service ? service.folders : [], fresh, groups, sort, folder => root.folderStatus(folder))
    readonly property var deviceOptions: Model.deviceOptions(service ? service.remoteDevices() : [], fresh)
    readonly property var shareableDeviceOptions: Model.deviceOptions(service ? service.shareableDevices() : [], fresh)
    readonly property bool busy: submitting || !!service && service.busy

    property string recentlyLinkedFolderId: ""
    property Timer linkedFeedback: Timer {
        interval: 10000
        onTriggered: root.recentlyLinkedFolderId = ""
    }
    function folderActive(folder) {
        return Model.folderActive(folder, fresh, service ? service.currentActivity : null);
    }
    function rescanning(folder) {
        if (!service || !folder || folder.paused || !service.busy)
            return false;
        if (service._actionName === "folder.rescan")
            return service._actionTargetId === folder.id;
        return service._actionName === "folder.rescan-all" && (service.scanning(folder.id) || service.scanningFolderIds().length === 0);
    }
    function folderStatus(folder) {
        return Model.folderStatus(folder, fresh, recentlyLinkedFolderId, folderActive(folder), rescanning(folder));
    }

    // Once the TUI or the GUI runs, the panel stays but leaves it the keyboard.
    property bool appStarted: false
    property string appWarning: ""
    readonly property bool keyboardNeeded: form !== "" || confirmation !== null || !!drift
    readonly property var apps: service ? service.apps || null : null
    property Connections appResults: Connections {
        target: root.apps
        function onStopped(message) {
            root.appWarning = message;
        }
    }
    function panelOpened() {
        appStarted = false;
        appWarning = "";
        if (apps)
            apps.check();
    }
    function startApp(name) {
        if (!apps)
            return;
        apps.start(name, function (found) {
            appStarted = appStarted || found;
            // What is only missing can be installed right here.
            var missing = !found && apps.isDefault(name);
            appWarning = missing ? "" : apps.help(name);
            if (missing && !confirmation && !form)
                confirmation = {
                    action: "app.command",
                    target: apps.commandWindow(name)
                };
        });
    }
    function copyAppCommand() {
        var shown = confirmation.target;
        apps.copyText(shown.copy);
        confirmation = null;
        focusRequested(null);
        showNotice(shown.notice);
    }
    function openAppPage() {
        if (confirmation && confirmation.action === "app.command")
            Qt.openUrlExternally(confirmation.target.repository);
    }

    signal focusRequested(var target)
    signal directoryPickerRequested

    function reconcile() {
        if (!service)
            return;
        if (form === "device-folders" && !submitting && !confirmation) {
            var current = service.folderIdsForDevice(draft.deviceId);
            setDraft("ids", current.filter(id => originalShareIds.indexOf(id) < 0 || draft.ids.indexOf(id) >= 0));
            originalShareIds = current.slice();
        } else if (form === "share-folder" && !submitting && service.folder(draft.folderId)) {
            // Saving writes the whole list: take over what changed elsewhere,
            // keep what was changed here.
            var members = service.remoteDeviceIdsForFolder(draft.folderId);
            setDraft("ids", draft.ids.filter(id => originalShareIds.indexOf(id) < 0 || members.indexOf(id) >= 0).concat(members.filter(id => originalShareIds.indexOf(id) < 0 && draft.ids.indexOf(id) < 0)));
            originalShareIds = members.slice();
        }
        selectedFolderId = Model.retainedSelection(service.folders, selectedFolderId);
        selectedDeviceId = Model.retainedSelection(service.remoteDevices(), selectedDeviceId);
    }

    property string linkingFolderId: ""
    // Omarchy confirms both directions before pausing or resuming.
    function toggleFolder(trigger) {
        if (!folder || !fresh)
            return false;
        return requestConfirmation(folder.paused ? "folder.resume" : "folder.pause", folder, trigger);
    }
    function resetFilters() {
        groups = ["ready", "active", "errors", "paused", "unknown"];
        sort = "name";
    }

    function toggleGroup(group) {
        groups = Model.toggled(groups, group);
    }

    function setDraft(key, value) {
        // DMS 2.0 text fields report programmatic changes as edits too.
        if ((draft[key] === undefined ? "" : draft[key]) === value)
            return;
        if (key === "folderId")
            idSuggestionPending = false;
        var next = Object.assign({}, draft);
        next[key] = value;
        draft = next;
    }

    function toggleDraft(id) {
        setDraft("ids", Model.toggled(draft.ids || [], id));
    }

    function begin(nextForm, value, trigger) {
        if (busy || confirmation)
            return false;
        if (form) {
            error = "Finish or cancel the current form first";
            return false;
        }
        var target = value || {};
        error = "";
        confirmation = null;
        returnFocus = trigger || null;
        originalShareIds = [];
        if (nextForm === "add-folder") {
            draft = {
                path: "",
                label: String(target.label || ""),
                folderId: String(target.folderId || ""),
                pendingDeviceId: String(target.deviceId || ""),
                ids: target.deviceId ? [target.deviceId] : []
            };
        } else if (nextForm === "add-device" || nextForm === "accept-device") {
            draft = {
                deviceId: String(target.id || ""),
                name: String(target.name || ""),
                address: String(target.address || "")
            };
        } else if (nextForm === "share-folder") {
            if (!service || !service.folder(target.id))
                return false;
            originalShareIds = service.remoteDeviceIdsForFolder(target.id).slice();
            draft = {
                folderId: target.id,
                ids: originalShareIds.slice()
            };
        } else if (nextForm === "device-folders") {
            if (!service || !service.device(target.id))
                return false;
            originalShareIds = service.folderIdsForDevice(target.id).slice();
            draft = {
                deviceId: target.id,
                name: target.name,
                ids: originalShareIds.slice()
            };
        } else {
            return false;
        }
        form = nextForm;
        if (nextForm === "add-folder" && !draft.folderId)
            suggestFolderId();
        return true;
    }

    // The Add form cannot accept an offer for a folder that is already here:
    // ask to share that folder with the offering device instead.
    function acceptFolderOffer(offer, trigger) {
        if (!offer.existing)
            return begin("add-folder", offer, trigger);
        return requestConfirmation("folder.share-offer", Object.assign({
            folderName: Model.folderName(service.folder(offer.folderId) || {
                id: offer.folderId
            }),
            folderLabel: service.folderLabel(offer.folderId),
            deviceName: service.deviceName(offer.deviceId)
        }, offer), trigger);
    }

    function chooseFolderOffer(value) {
        if (!service || busy || confirmation || form !== "add-folder")
            return false;
        var offer = value ? service.pendingFolderOffers().find(item => JSON.stringify([item.folderId, item.deviceId]) === value) : null;
        if (value && (!offer || offer.encrypted)) {
            error = "This invitation is no longer available";
            return false;
        }
        if (offer && offer.existing)
            return acceptFolderOffer(offer, returnFocus);
        error = "";
        draft = Object.assign({}, draft, offer ? {
            label: offer.label,
            folderId: offer.folderId,
            pendingDeviceId: offer.deviceId,
            ids: [offer.deviceId]
        } : {
            label: "",
            folderId: "",
            pendingDeviceId: "",
            ids: []
        });
        if (!offer)
            suggestFolderId();
        return true;
    }

    function suggestFolderId() {
        if (!service || busy || confirmation || form !== "add-folder" || draft.pendingDeviceId)
            return false;
        error = "";
        idSuggestionPending = service.requestFolderIdSuggestion();
        if (!idSuggestionPending)
            error = service.actionError || "Could not generate a folder ID";
        return idSuggestionPending;
    }

    function connectionChanged() {
        if (submitting || form || confirmation && confirmation.action !== "app.command") {
            submitting = false;
            pendingAction = "";
            submittedDraft = null;
            confirmation = null;
            error = "The connection changed or an operation was interrupted. Refresh and review your draft before retrying.";
        }
        idSuggestionPending = false;
        linkingFolderId = "";
        recentlyLinkedFolderId = "";
    }

    function closeForm() {
        if (submitting)
            return false;
        confirmation = null;
        idSuggestionPending = false;
        form = "";
        draft = ({});
        originalShareIds = [];
        error = "";
        focusRequested(returnFocus);
        returnFocus = null;
        return true;
    }

    function cancelConfirmation() {
        if (submitting && confirmation.action !== "app.command")
            return false;
        // Declining to share leaves the refusal the Add form would give.
        if (confirmation && confirmation.action === "folder.share-offer")
            service.actionError = "Folder ID is already configured";
        confirmation = null;
        focusRequested(returnFocus);
        return true;
    }

    function requestConfirmation(action, target, trigger) {
        if (busy || confirmation)
            return false;
        if (form && !(form === "add-folder" && (action === "folder.add-existing" || action === "folder.share-offer"))) {
            error = "Finish or cancel the current form first";
            return false;
        }
        confirmation = {
            action: action,
            target: JSON.parse(JSON.stringify(target || {}))
        };
        returnFocus = trigger || returnFocus;
        error = "";
        return true;
    }

    function reject(message) {
        error = message;
        submitting = false;
        pendingAction = "";
        return false;
    }

    function validFolderOffer(target) {
        return !target.pendingDeviceId || service.pendingFolderOffers().some(offer => offer.folderId === target.folderId && offer.deviceId === target.pendingDeviceId && !offer.encrypted);
    }

    function submit() {
        if (busy || !service || confirmation || !form)
            return false;
        if (!fresh)
            return reject("Status is stale; refresh before changing Syncthing");
        if (form === "add-folder" && !validFolderOffer(draft))
            return reject("The invitation changed or disappeared; your draft has been kept");
        if (form === "accept-device" && !service.pendingDevices.some(device => device.id === draft.deviceId))
            return reject("The device invitation disappeared; your draft has been kept");
        if (form === "device-folders" && Model.removedShares(originalShareIds, draft.ids).length === 0)
            return reject("Uncheck a folder to remove its share");
        error = "";
        submitting = true;
        submittedDraft = JSON.parse(JSON.stringify(draft));
        var accepted = false;
        if (form === "add-folder") {
            submittedDraft.path = String(draft.path || "");
            submittedDraft.folderId = String(draft.folderId || "").trim();
            if (!submittedDraft.path.trim() || !submittedDraft.folderId)
                return reject("Directory and Folder ID are required");
            submittedDraft.label = String(draft.label || "").trim() || Model.pathLabel(submittedDraft.path);
            pendingAction = "folder.add-existing";
            accepted = service.addFolder(Object.assign({}, submittedDraft, {
                deviceIds: draft.ids.slice()
            }));
        } else if (form === "add-device" || form === "accept-device") {
            var deviceId = String(draft.deviceId || "").trim();
            if (!deviceId)
                return reject("Device ID is required");
            pendingAction = "device.add";
            accepted = service.addDevice(deviceId, draft.name);
        } else if (form === "share-folder") {
            if (!service.folder(draft.folderId))
                return reject("This folder no longer exists; your draft has been kept");
            pendingAction = "folder.set-sharing";
            accepted = service.setFolderSharing(draft.folderId, draft.ids.slice());
        } else if (form === "device-folders") {
            if (!service.device(draft.deviceId))
                return reject("This device no longer exists; your draft has been kept");
            pendingAction = "device.remove-folder-shares";
            accepted = service.removeDeviceFolderShares(draft.deviceId, Model.removedShares(originalShareIds, draft.ids), draft.name);
        }
        if (!accepted)
            return reject(service.actionError || "Action is unavailable");
        return true;
    }

    function requestServiceToggle(trigger) {
        if (!service || !service.canControlService || submitting || form || confirmation)
            return false;
        if (service.busy)
            return service.queueServiceToggle();
        var action = service.lifecycle.active ? "lifecycle.stop" : "lifecycle.start";
        return service.runAction(action, {}, service.lifecycle.active ? "" : "Syncthing started", "");
    }

    readonly property var drift: !!service && !form && !confirmation && service.canControlService ? Model.driftDecision(service.desiredServiceState, service.lifecycle) : null
    function chooseDrift(item) {
        if (busy)
            return false;
        if (item.side === "system")
            return service.setServiceEnabled(item.value === "enabled");
        service.desiredStateChosen(item.value);
        return true;
    }

    function acceptConfirmation() {
        if (confirmation && confirmation.action === "app.command") {
            copyAppCommand();
            return true;
        }
        if (busy || !confirmation || !service)
            return false;
        var request = confirmation;
        var target = request.target;
        var action = request.action;
        var accepted = false;
        if (action.indexOf("lifecycle.") !== 0 && !fresh)
            return reject("Status is stale; refresh before changing Syncthing");
        if (action === "folder.add-existing" && !validFolderOffer(target))
            return reject("The invitation changed or disappeared; your draft has been kept");
        if (action === "device.dismiss-pending" && !service.pendingDevices.some(device => device.id === target.id) || (action === "folder.dismiss-pending" || action === "folder.share-offer") && !service.pendingFolderOffers().some(offer => offer.folderId === target.folderId && offer.deviceId === target.deviceId))
            return reject("The invitation disappeared; nothing was changed");
        if (["folder.forget", "folder.pause", "folder.resume"].indexOf(action) >= 0 && !service.folder(target.id) || action === "device.remove" && !service.device(target.id) || action === "folder.share-offer" && !service.folder(target.folderId))
            return reject("This target no longer exists; nothing was changed");
        // The same ID may name another folder by now.
        if (["folder.forget", "folder.pause", "folder.resume"].indexOf(action) >= 0 && service.folder(target.id).path !== target.path)
            return reject("This folder was replaced; nothing was changed");
        submitting = true;
        // The core answers for the sharing change that accepts the offer.
        pendingAction = action === "folder.share-offer" ? "folder.set-sharing" : action;
        if (action === "folder.forget")
            accepted = service.forgetFolder(target.id);
        else if (action === "device.remove")
            accepted = service.removeDevice(target.id, target.name);
        else if (action === "device.dismiss-pending")
            accepted = service.dismissPendingDevice(target.id, target.name);
        else if (action === "folder.dismiss-pending")
            accepted = service.dismissPendingFolder(target.folderId, target.deviceId);
        else if (action === "folder.share-offer")
            accepted = service.shareFolderWithOffer(target.folderId, target.deviceId);
        else if (action === "folder.pause" || action === "folder.resume") {
            linkingFolderId = action === "folder.resume" ? target.id : "";
            accepted = service.setFolderPaused(target.id, action === "folder.pause");
            if (!accepted)
                linkingFolderId = "";
        } else if (action === "folder.add-existing")
            accepted = service.addFolder(Object.assign({}, target, {
                createDirectory: true
            }));
        else if (action === "lifecycle.start" || action === "lifecycle.stop")
            accepted = service.runAction(action, {}, action === "lifecycle.start" ? "Syncthing started" : "", "");
        if (!accepted)
            return reject(service.actionError || "Action is unavailable");
        return true;
    }

    function settled(action, ok, data, failure) {
        if (action === "folder.resume") {
            if (ok && linkingFolderId) {
                recentlyLinkedFolderId = linkingFolderId;
                linkedFeedback.restart();
            }
            linkingFolderId = "";
        }
        if (action === "folder.suggest-id") {
            var applySuggestion = idSuggestionPending && form === "add-folder" && !draft.pendingDeviceId;
            idSuggestionPending = false;
            if (applySuggestion) {
                if (ok && data && data.folderId)
                    setDraft("folderId", String(data.folderId));
                else
                    error = failure && failure.message || "Could not generate a folder ID";
            }
            return;
        }
        if (!pendingAction || action !== pendingAction)
            return;
        submitting = false;
        pendingAction = "";
        if (!ok) {
            if (action === "folder.add-existing" && failure && failure.code === "path_missing" && !confirmation) {
                // Omarchy asks to create the directory instead of reporting an error.
                service.actionError = "";
                requestConfirmation("folder.add-existing", Object.assign({}, submittedDraft, {
                    deviceIds: (submittedDraft.ids || []).slice()
                }), returnFocus);
                return;
            }
            // Omarchy's dialog closes on an answer; the error shows in the header.
            error = String(failure && failure.message || "Action failed; your draft has been kept");
            if (confirmation) {
                confirmation = null;
                focusRequested(returnFocus);
            }
            return;
        }
        confirmation = null;
        closeForm();
    }

    onServiceChanged: {
        connectionChanged();
        reconcile();
    }
    property Connections coreGeneration: Connections {
        target: root.service ? root.service.core || null : null
        function onGenerationChanged() {
            root.connectionChanged();
        }
    }

    property Connections serviceConnections: Connections {
        target: root.service
        function onFoldersChanged() {
            root.reconcile();
        }
        function onDevicesChanged() {
            root.reconcile();
        }
        function onActionFinished(action, ok, data, error) {
            root.settled(action, ok, data, error);
        }
    }
}
