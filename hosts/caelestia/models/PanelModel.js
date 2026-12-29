.pragma library

var overviewPopout = "syncshell-overview";

// Omarchy's folder prompts bold the label; user text must not become markup.
function escapeStyled(value) {
    return String(value || "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}
// The questions in the words of all hosts: the button names the action. The
// question is styled text; a device without a name goes by its short ID.
function question(action, about) {
    var name = "<b>" + escapeStyled(about.name || String(about.id || "").split("-")[0]) + "</b>";
    var folderId = "Folder ID: " + about.id;
    switch (action) {
    case "folder.dismiss-pending":
        return { title: "Reject folder request for " + name + " (by " + escapeStyled(about.by) + ")?",
            detail: "The folder is not added, and this device will not offer it again.",
            confirm: "Reject request", cancel: "Keep request" };
    case "device.dismiss-pending":
        return { title: "Dismiss pending request from " + name + "?",
            detail: "It can reappear if the device connects again.",
            confirm: "Dismiss request", cancel: "Keep request" };
    case "device.remove":
        return { title: "Remove " + name + " from this device?",
            detail: "Folder sharing with it will be removed locally. Local folders and files remain.\n"
                + "The other device is unchanged.",
            confirm: "Remove device", cancel: "Cancel" };
    case "folder.pause":
        return { title: "Unlink the folder " + name + "?",
            detail: "Syncthing will pause synchronization. Its configuration and local files remain.\n" + folderId,
            confirm: "Unlink", cancel: "Cancel" };
    case "folder.resume":
        return { title: "Link the folder " + name + "?",
            detail: "Syncthing will resume synchronization for this folder.\n" + folderId,
            confirm: "Link", cancel: "Cancel" };
    case "folder.forget":
        return { title: "Forget the folder " + name + "?",
            detail: "This removes only its Syncthing configuration. The directory and data files will not be deleted. "
                + (about.marker === ".stfolder" ? "Syncthing will also attempt to remove its internal .stfolder marker. " : "")
                + "Rejoining the same remote folder requires this exact " + folderId,
            confirm: "Forget", cancel: "Cancel" };
    case "folder.set-sharing":
        // Asked only for a request whose folder is already here.
        return { title: "Share the folder " + name + " with " + escapeStyled(about.by) + "?",
            detail: "Folder ID " + about.id + " already exists here under folder label " + about.label + ".",
            confirm: "Share", cancel: "Cancel" };
    case "folder.add-existing":
        return { title: "Create directory?", detail: "Create " + about.path + " and add the folder?",
            confirm: "Create and add", cancel: "Cancel" };
    case "lifecycle.enable":
        return { title: "Enable autostart?", detail: "Syncthing starts when you log in.",
            confirm: "Enable", cancel: "Cancel" };
    case "lifecycle.disable":
        return { title: "Disable autostart?", detail: "Syncthing no longer starts when you log in.",
            confirm: "Disable", cancel: "Cancel" };
    case "webui.remove-profile":
        return { title: "Restore the default Web UI?",
            detail: "Syncthing returns to its default Web UI and the Web UI themes Syncshell added are removed. "
                + "Folders and files stay as they are.",
            confirm: "Restore", cancel: "Cancel" };
    }
}

// Omarchy's words for a request whose folder is already here: accepting it
// shares that folder instead of adding one.
function offerHelp(offer, by) {
    return offer.existing ? "This folder already exists here.\nAccepting shares it with " + by + "." : "";
}

function pathLabel(path) {
    var value = String(path || "").replace(/\/+$/, "");
    if (String(path || "").charAt(0) === "/" && value === "")
        return "/";
    var parts = value.split("/");
    return parts.length > 0 && parts[parts.length - 1] ? parts[parts.length - 1] : "Folder";
}

// Omarchy's choice between the saved preference and systemd's autostart state.
function driftDecision(config, lifecycle) {
    var unit = String(lifecycle && lifecycle.unitFileState || "");
    var active = String(lifecycle && lifecycle.activeState || "");
    if (config === unit || (unit !== "enabled" && unit !== "disabled") || (active !== "active" && active !== "inactive"))
        return null;
    var preferred = active === "active" ? "enabled" : "disabled";
    var system = { side: "system", value: config, label: (config === "enabled" ? "Enable" : "Disable") + " systemd autostart" };
    var host = { side: "config", value: unit, label: "Set Syncthing config to " + unit };
    if (system.value === preferred)
        system.label += " (preferred)";
    else
        host.label += " (preferred)";
    return {
        first: system.value === preferred ? system : host,
        second: system.value === preferred ? host : system,
        message: "Syncthing config (" + config + ") differs from its systemd autostart setting (" + unit + ").\n\nPlease choose:"
    };
}

function clone(value) { return JSON.parse(JSON.stringify(value)); }
function byId(rows, id) { return (rows || []).find(row => row.id === id) || null; }
function label(row) { return String(row.label || row.name || row.path || row.id || ""); }
function bytes(value) {
    var n = Math.max(0, Number(value || 0)), units = ["B", "KiB", "MiB", "GiB", "TiB"], i = 0;
    while (n >= 1024 && i < units.length - 1) { n /= 1024; i++; }
    return (i ? n.toFixed(1) : String(Math.round(n))) + " " + units[i];
}
function folderGroup(folder, fresh) {
    if (!fresh) return "unknown";
    if (folder.paused) return "paused";
    var s = folder.status || {};
    if (s.problem) return "errors";
    if (s.outOfSync) return s.outOfSync === "waiting" ? "active" : "errors";
    if (s.needTotalItems || s.state === "syncing" || String(s.state).indexOf("scan") === 0) return "active";
    return s.state === "idle" ? "ready" : "unknown";
}
function options(rows, search, filters, sort, fresh, presentation) {
    var query = String(search || "").toLowerCase();
    return (rows || []).filter(row => {
        return matchesSearch([label(row), row.path, row.id, row.address].join(" "), query)
            && (filters === null || filters.includes(folderGroup(row, fresh)));
    }).slice().sort((a, b) => {
        var rank = row => sort === "name" || folderGroup(row, fresh) === sort ? 0 : 1;
        return rank(a) - rank(b) || label(a).toLowerCase().localeCompare(label(b).toLowerCase())
            || a.id.localeCompare(b.id);
    }).map(row => {
        var state = filters === null ? deviceStatus(row, fresh) : presentation ? presentation(row) : folderStatus(row, fresh);
        // The detail is only searched, not shown.
        return { value: row.id, label: label(row), detail: (row.path || row.address || "") + " · " + row.id,
            status: state, role: filters === null ? deviceStateRole(state)
                // A failed file keeps its mark while others still sync.
                : folderGroup(row, fresh) === "errors" && hasErrors(row) ? "error" : folderStateRole(state),
            help: filters === null ? deviceStateHelp(state) : stateHelp(state), group: filters === null ? "" : folderGroup(row, fresh) };
    });
}
// One that is gone leaves none selected: with the first one instead, the next
// click would hit the wrong folder or device.
function selectedId(rows, id) {
    return !rows.length ? "" : id || rows[0].id;
}
function initialView() {
    return { tab: "folders", anchorCenter: 0, folderId: "", deviceId: "", filters: ["active", "errors", "paused", "ready", "unknown"],
        sort: "name", more: false, form: "", draft: {}, confirmation: null,
        settingsDraft: null };
}
function syncInProgress(a) {
    return !!a && a.online && (a.syncingFolderCount > 0 || !!(a.currentActivity && a.currentActivity.detail)
        || (a.busy && String(a._actionName).indexOf("folder.rescan") === 0));
}
// Same precedence as Omarchy's iconVariant.
function statusVariant(a) {
    if (!a || String(a.phase).indexOf("core-") === 0) return "notify";
    if (a.canControlService && a.lifecycle && a.lifecycle.active === false) return "pause";
    if (!a.online) return ["discovering", "loading", "starting"].indexOf(a.phase) >= 0 ? "sync" : "notify";
    // A folder that waits for the user does not resolve by itself.
    if (a.folderProblemCount > 0 || a.outOfSyncFolderCount > 0) return "notify";
    if (syncInProgress(a)) return "sync";
    return "default";
}
function statusIconUrl(bundleRoot, variant, themed) {
    return bundleRoot ? fileUrl(bundleRoot + "/assets/" + (themed ? "mono/" : "") + "status-" + variant + ".svg") : "";
}
function barTooltip(a) {
    if (!a) return "Syncthing unavailable";
    if (a.installation && a.installation.available === false) return "Syncthing: Syncthing is not installed";
    if (a.canControlService && a.lifecycle && a.lifecycle.active === false) return "Syncthing: Syncing stopped";
    if (!(a.outOfSyncFolderCount > 0) && syncInProgress(a)) return "Syncthing: Sync in progress...";
    return "Syncthing: " + a.summaryText;
}
function formatCount(value) {
    var count = Math.max(0, Number(value || 0));
    if (count >= 1000000) return (count / 1000000).toFixed(1) + "m";
    if (count >= 1000) return (count / 1000).toFixed(count >= 10000 ? 0 : 1) + "k";
    return String(Math.round(count));
}
function fileCount(value) { return formatCount(value) + (Number(value) === 1 ? " file" : " files"); }
function plural(count, noun) { return count + " " + noun + (count === 1 ? "" : "s"); }
function defaultView(view) { return view.sort === "name" && initialView().filters.every(group => view.filters.includes(group)); }
function toggle(ids, id) { return ids.includes(id) ? ids.filter(x => x !== id) : ids.concat([id]); }


function remoteShare(folder, device, fresh) {
    var member = (folder.devices || []).find(d => d.id === device.id);
    return fresh && device.connected && !device.paused && member ? member.remoteState || "unknown" : "unknown";
}
function remoteShareDescription(state) {
    return ({ valid: "Remote share confirmed", paused: "Remote folder paused",
        notSharing: "Remote is not sharing back" })[state] || "Remote acceptance unconfirmed";
}

// One page at a time, main panel or form, as Caelestia's own popouts switch
// pages; the host anchors its center and morphs to its height.
function geometry(width, height, availableWidth, availableHeight, center, padding) {
    var maxHeight = Math.max(1, Math.floor(availableHeight - padding * 2));
    var h = Math.min(height, maxHeight);
    // On a whole pixel: between two, the font rounds some rows up and others
    // down, and their signs sit a pixel off in their buttons.
    var top = Math.max(0, Math.min(Math.round(center - h / 2), Math.floor(maxHeight - h)));
    return { width: Math.min(availableWidth - padding * 2, width), height: h, center: top + h / 2 };
}
function fileUrl(path) { return "file://" + String(path).split("/").map(encodeURIComponent).join("/"); }

function matchesSearch(label, query) {
    var text = String(label || "").toLowerCase();
    var needle = String(query || "").trim().toLowerCase();
    var position = 0;
    for (var i = 0; i < needle.length; i++) {
        position = text.indexOf(needle[i], position);
        if (position < 0) return false;
        position++;
    }
    return true;
}
// Fuzzy on names like Omarchy; IDs and paths need a substring, as a fuzzy hit is
// almost certain in a long path.
function matchesOption(option, query) {
    var needle = String(query || "").trim().toLowerCase();
    return matchesSearch(option.label, query) || [option.value, option.detail].some(text => String(text || "").toLowerCase().indexOf(needle) >= 0);
}
function deviceStatus(device, fresh) {
    if (!device) return "";
    return !fresh ? "UNKNOWN" : device.paused ? "PAUSED" : device.connected ? "CONNECTED" : "DISCONNECTED";
}

// Omarchy's state meanings (docs/status-colors.md): success when settled,
// warning while moving or paused, error on failure, muted when unknown.
function folderStateRole(state) {
    if (state === "SYNCED" || state === "LINKED")
        return "success";
    if (state === "ERROR")
        return "error";
    if (["UNLINKED", "SCANNING", "SCAN+SYNC", "SYNCING", "OUT OF SYNC", "WAITING"].indexOf(state) >= 0)
        return "warning";
    return "muted";
}

function deviceStateRole(state) {
    return state === "CONNECTED" ? "success" : state === "PAUSED" ? "warning" : "muted";
}

function deviceStateHelp(state) {
    return state === "CONNECTED" ? "CONNECTED · Available" : state === "PAUSED" ? "PAUSED · Connections disabled"
        : state === "UNKNOWN" ? stateHelp(state) : state;
}

// Omarchy's activity colours: info while syncing, error removing, success upload.
function activityRole(action) {
    return action === "removing" ? "error" : action === "upload" ? "success" : "info";
}

// Caelestia has no warning or info role, and its success and error tones come
// out pale on most schemes, so all four signals keep fixed Material hues that
// read alike on every wallpaper.
var SUCCESS = "#4caf50";
var WARNING = "#ff9800";
var ERROR = "#f44336";
var INFO = "#2196f3";
function statusColour(palette, role) {
    return role === "success" ? SUCCESS : role === "error" ? ERROR
        : role === "warning" ? WARNING : role === "info" ? INFO : palette.m3onSurfaceVariant;
}

function folderStatus(folder, fresh, recentlyLinkedId, activity, rescanning) {
    if (!folder || !fresh) return "UNKNOWN";
    if (folder.paused) return "UNLINKED";
    var s = folder.status || {};
    // One unreadable file must not hide a whole download.
    if (s.problem && s.state !== "syncing") return "ERROR";
    // Set by the core for an idle folder that still differs from the cluster:
    // it is not syncing, it waits for the user or for a device.
    var syncing = !s.outOfSync && s.needTotalItems > 0 || s.state === "syncing" || !!activity;
    if (rescanning || String(s.state).indexOf("scan") === 0)
        return syncing ? "SCAN+SYNC" : "SCANNING";
    if (folder.id === recentlyLinkedId) return "LINKED";
    if (syncing) return "SYNCING";
    if (s.outOfSync) return s.outOfSync === "waiting" ? "WAITING" : "OUT OF SYNC";
    return s.state === "idle" ? "SYNCED" : "UNKNOWN";
}
function stateHelp(state) {
    return state + " · " + ({ UNKNOWN: "Status unavailable", UNLINKED: "Syncing paused",
        ERROR: "Needs attention", SCANNING: "Rescanning local files",
        SYNCING: "Applying changes", "SCAN+SYNC": "Rescanning and syncing",
        LINKED: "Newly linked", SYNCED: "Up to date", "OUT OF SYNC": "Waits for your decision",
        WAITING: "No connected device has the data" }[state] || "Status unavailable");
}
// Like Omarchy, the configured label joins only transient states.
function folderMeta(folder, fresh, localDeviceId, rescanning) {
    if (!folder) return "";
    var s = folder.status || {};
    var pathName = String(folder.path || "").replace(/\/+$/, "").split("/").pop();
    var suffix = folder.label && folder.label !== pathName ? " · " + folder.label : "";
    // Syncthing reports 0 files for a paused folder, which would look like a loss.
    if (!fresh && !folder.paused) return "Last reported: " + fileCount(s.globalFiles) + " · " + bytes(s.globalBytes) + suffix;
    if (s.problem)
        return (s.error || (s.errors || [])[0]?.error || "Folder needs attention") + suffix;
    if (folder.paused) return "Syncing paused" + suffix;
    if (rescanning || String(s.state).indexOf("scan") === 0) return "Scanning local changes" + suffix;
    if (s.outOfSync === "override") return "Remote changes · override in Web UI" + suffix;
    if (s.outOfSync === "revert") return "Local changes · revert in Web UI" + suffix;
    if (s.outOfSync === "waiting")
        return formatCount(s.needTotalItems) + " item" + (s.needTotalItems === 1 ? "" : "s") + " remaining · no device has "
            + (s.needTotalItems === 1 ? "it" : "them") + suffix;
    if (s.needTotalItems > 0 || s.state === "syncing")
        return formatCount(s.needTotalItems) + " item" + (s.needTotalItems === 1 ? "" : "s") + " remaining"
            + (s.needBytes > 0 ? " · " + bytes(s.needBytes) : "") + suffix;
    var localOnly = !(folder.devices || []).some(d => d.id && d.id !== localDeviceId);
    return fileCount(s.globalFiles) + " · " + (localOnly ? "local only" : bytes(s.globalBytes));
}
function folderActivity(folder, fresh, activity) {
    return folder && fresh && activity && activity.folderId === folder.id && activity.detail
        ? String(activity.action || "Syncing") + " " + activity.detail : "";
}

function totals(folders) {
    return (folders || []).reduce((sum, f) => ({
        files: sum.files + Number((f.status || {}).globalFiles || 0),
        bytes: sum.bytes + Number((f.status || {}).globalBytes || 0)
    }), { files: 0, bytes: 0 });
}

function hasErrors(folder) {
    // Decided by the core: files that only wait for a device are none.
    return !!(folder && folder.status && folder.status.problem);
}
function errorDetails(folder) {
    if (!hasErrors(folder)) return "";
    var s = folder.status || {}, groups = Object.create(null);
    var errors = s.errors || [];
    errors.forEach(e => {
        var reason = e.error || "Unknown error";
        if (!groups[reason]) groups[reason] = [];
        if (e.path) groups[reason].push(e.path);
    });
    var details = Object.keys(groups).map(reason => reason + (groups[reason].length ? "\n" + groups[reason].join("\n") : ""));
    if (s.error) details.unshift(s.error);
    var count = Math.max(Number(s.pullErrors || 0), errors.length);
    var summary = count ? "Showing " + errors.length + " of " + count + " current error" + (count === 1 ? "" : "s") + "." : "";
    if (errors.length < count) summary += " Open Web UI for the full list.";
    return (details.join("\n\n") || "Syncthing reported no error details.") + (summary ? "\n\n" + summary : "");
}

// A verified stopped unit is a status, not a failed API connection.
function serviceStopped(service) {
    return !!service && !!service.core && service.core.protocolReady === true
        && service.canControlService === true && !service.online
        && !!service.lifecycle && service.lifecycle.active === false;
}

// Unknown until the core has reported once; a remote instance needs none here.
function syncthingMissing(service) {
    return !!service && !service.online && !!service.installation && service.installation.available === false;
}

function serviceError(service) {
    if (!service)
        return "";
    return String(service.actionError || (!serviceStopped(service) && !syncthingMissing(service) ? service.lastError : "") || "");
}

// Omarchy's header colours: only the expected states are quiet.
function connectionRole(service) {
    return serviceError(service) ? "error" : syncthingMissing(service) ? "warning" : "muted";
}

// Omarchy's line in place of an empty folder list; "" while there are folders,
// so filters and search that match nothing keep the list.
function folderPlaceholder(service) {
    if (service && (service.folders || []).length > 0)
        return "";
    return service && service.online ? "No folders configured." : "Folder status is unavailable.";
}

function connectionMessage(service) {
    if (!service)
        return "Starting Syncshell";
    if (syncthingMissing(service))
        return "Syncthing is not installed. Open More for help.";
    if (serviceStopped(service))
        return "Syncing stopped";
    return service.online ? "" : String(service.summaryText || "Syncthing unavailable");
}
