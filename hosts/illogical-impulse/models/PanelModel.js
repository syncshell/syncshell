.pragma library

function clone(value) {
    return JSON.parse(JSON.stringify(value));
}

function byId(rows, id) {
    return (rows || []).find(function (row) { return row.id === id; }) || null;
}

function basename(path) {
    return String(path || "").replace(/\/+$/, "").split("/").pop() || "/";
}

// Omarchy's groups: a paused folder counts as paused whatever its last state.
function folderGroup(folder, fresh) {
    if (!fresh) return "unknown";
    if (folder.paused) return "paused";
    var status = folder.status || {};
    if (status.problem) return "errors";
    if (status.outOfSync) return status.outOfSync === "waiting" ? "active" : "errors";
    if (String(status.state).indexOf("scan") === 0 || status.state === "syncing"
            || status.needTotalItems > 0) return "active";
    return status.state === "idle" ? "ready" : "unknown";
}

// The directory's name, and its path where two are called the same.
function listName(folder, folders) {
    var label = basename(folder.path) || folder.label || folder.id;
    var duplicate = (folders || []).some(function (other) {
        return other.id !== folder.id && basename(other.path) === label;
    });
    return label + (duplicate ? " (" + folder.path + ")" : "");
}

function folderOptions(folders, fresh, groups, sort, query, stateOf) {
    var rows = (folders || []).map(function (folder) {
        var state = stateOf ? stateOf(folder) : folderStatus(folder, fresh, false, false);
        return {
            id: folder.id,
            label: listName(folder, folders),
            // Only searched, not shown.
            description: [folder.label, folder.path, folder.id].filter(Boolean).join(" · "),
            group: folderGroup(folder, fresh),
            status: state,
            // A failed file keeps its mark while others still sync.
            role: folderGroup(folder, fresh) === "errors" && hasErrors(folder) ? "danger" : folderStateRole(state),
            help: folderStateHelp(state)
        };
    });
    rows = rows.filter(function (row) {
        return (!groups || groups.indexOf(row.group) >= 0) && matches(row, query);
    });
    return rows.sort(function (a, b) {
        var priority = (a.group === sort ? 0 : 1) - (b.group === sort ? 0 : 1);
        if ((sort === "active" || sort === "errors") && priority) return priority;
        var left = a.label.toLowerCase(), right = b.label.toLowerCase();
        return left < right ? -1 : left > right ? 1 : a.id.localeCompare(b.id);
    });
}

function matches(row, query) {
    var haystack = [row.label, row.description, row.id].join(" ").toLowerCase();
    return String(query || "").toLowerCase().trim().split(/\s+/).every(function (word) {
        return haystack.indexOf(word) >= 0;
    });
}

function toggle(ids, id) {
    return ids.indexOf(id) < 0 ? ids.concat([id]) : ids.filter(function (value) { return value !== id; });
}

function allState(ids, available) {
    var count = available.filter(function (id) { return ids.indexOf(id) >= 0; }).length;
    return count === 0 ? "none" : count === available.length ? "all" : "mixed";
}

function toggleAll(ids, visible) {
    if (allState(ids, visible) === "all")
        return ids.filter(function (id) { return visible.indexOf(id) < 0; });
    return ids.concat(visible.filter(function (id) { return ids.indexOf(id) < 0; }));
}

function bytes(value) {
    var size = Math.max(0, Number(value || 0)), unit = 0;
    var units = ["B", "KiB", "MiB", "GiB", "TiB"];
    while (size >= 1024 && unit < units.length - 1) { size /= 1024; unit++; }
    return (unit ? size.toFixed(size >= 10 ? 0 : 1) : String(Math.round(size))) + " " + units[unit];
}

// Each pane is bounded separately; opening a form never moves the main pane.
// `gap` keeps the panes off the bar; the side card itself touches the main pane:
// `overlap` is the transparent room both windows keep around their cards.
// The trigger along the bar, the whole bar across it: the panel keeps its
// distance from the bar and not from the icon inside.
function anchorOnBar(edge, item, thickness, screenWidth, screenHeight) {
    var vertical = edge === "left" || edge === "right";
    return {x: vertical ? (edge === "right" ? screenWidth - thickness : 0) : item.x,
        y: vertical ? item.y : edge === "bottom" ? screenHeight - thickness : 0,
        width: vertical ? thickness : item.width, height: vertical ? item.height : thickness};
}

function geometry(screenWidth, screenHeight, anchor, mainSize, sideSize, edge, gap, padding, overlap) {
    overlap = overlap || 0;
    var left = edge === "left" ? anchor.x + anchor.width + gap : padding;
    var right = edge === "right" ? anchor.x - gap : screenWidth - padding;
    var top = edge === "top" ? anchor.y + anchor.height + gap : padding;
    var bottom = edge === "bottom" ? anchor.y - gap : screenHeight - padding;
    left = Math.max(padding, Math.min(left, screenWidth - padding - 1));
    right = Math.max(left + 1, Math.min(right, screenWidth - padding));
    top = Math.max(padding, Math.min(top, screenHeight - padding - 1));
    bottom = Math.max(top + 1, Math.min(bottom, screenHeight - padding));
    var width = Math.min(mainSize.width, right - left);
    var height = Math.min(mainSize.height, bottom - top);
    var x = edge === "left" ? left : edge === "right" ? right - width : anchor.x + anchor.width - width;
    var y = edge === "bottom" ? bottom - height : edge === "top" ? top : anchor.y;
    x = Math.max(left, Math.min(x, right - width));
    y = Math.max(top, Math.min(y, bottom - height));
    var sideWidth = Math.min(sideSize.width, right - left);
    var sideHeight = Math.min(sideSize.height, bottom - top);
    var sideX = x + width - overlap;
    var sideY = Math.max(top, Math.min(y + (sideSize.offset || 0), bottom - sideHeight));
    var stacked = false;
    if (sideX + sideWidth > right) {
        sideX = x - sideWidth + overlap;
        if (sideX < left) {
            stacked = sideSize.visible !== false;
            sideX = Math.max(left, Math.min(x, right - sideWidth));
            if (stacked) {
                sideHeight = Math.min(sideHeight, Math.max(1, (bottom - top + overlap) * 0.5));
                height = Math.min(height, Math.max(1, bottom - top - sideHeight + overlap));
                y = edge === "bottom" ? bottom - height : top;
                sideY = edge === "bottom" ? y - sideHeight + overlap : y + height - overlap;
            }
        }
    }
    return {main: {x: x, y: y, width: width, height: height},
        side: {x: sideX, y: sideY, width: sideWidth, height: sideHeight}, stacked: stacked};
}

function deviceFolderOptions(folders, device, fresh, unconfirmed) {
    if (!device) return [];
    return folders.filter(folder => (folder.devices || []).some(member => member.id === device.id))
        .map(function (folder) {
            var member = folder.devices.find(member => member.id === device.id);
            var state = fresh && device.connected && !device.paused ? member.remoteState : "unknown";
            var confirmed = state === "valid" || state === "paused";
            return {id: folder.id, label: folder.label || basename(folder.path) || folder.id,
                confirmed: confirmed, trailing: state === "notSharing"
                    ? "Remote is not sharing back" : !confirmed ? "Remote acceptance unconfirmed"
                    : state === "paused" ? "Remote folder paused" : ""};
        }).filter(row => row.confirmed !== unconfirmed);
}

function folderDisplay(folder, fresh, rescanning) {
    var status = folder.status || {};
    var errors = hasErrors(folder);
    var scanning = rescanning || String(status.state || "").indexOf("scan") === 0;
    // Set by the core for an idle folder that still differs from the cluster:
    // it is not syncing, it waits for the user or for a device.
    var outOfSync = String(status.outOfSync || "");
    var syncing = status.state === "syncing" || !outOfSync && Number(status.needTotalItems || 0) > 0;
    var unknown = !fresh || !status.state || status.state === "unknown";
    var label = unknown ? "Unknown"
        : folder.paused ? "Paused" : errors ? "Errors"
        : scanning && syncing ? "Scanning and syncing" : scanning ? "Scanning"
        : syncing ? "Syncing" : outOfSync === "waiting" ? "Waiting" : outOfSync ? "Out of sync" : "Up to date";
    return {label: label, hasErrors: errors, scanning: scanning, syncing: syncing,
        role: unknown ? "muted" : folder.paused ? "warning" : errors ? "danger"
            : scanning ? "warning" : syncing ? "accent" : outOfSync ? "warning" : "success",
        help: unknown ? (!fresh ? "Current status unavailable; values are last reported" : "Folder status not yet available")
            : folder.paused ? "Synchronization is paused; files are kept"
            : errors ? "Open diagnostics for affected paths and error reasons"
            : scanning ? "Reading local changes; completion waits for the scan to settle"
            : syncing ? "Changes remain to be synchronized"
            : outOfSync === "waiting" ? "No connected device has the remaining data"
            : outOfSync ? "Waits for your decision in the Web UI" : "No pending changes reported"};
}

function diagnostics(folders, fresh) {
    return (folders || []).filter(folder => folderDisplay(folder, fresh, false).hasErrors)
        .map(function (folder) {
            var status = folder.status || {}, errors = status.errors || [];
            return {id: folder.id, label: folder.label || basename(folder.path) || folder.id,
                path: folder.path || "", reason: String(status.error || ""),
                errors: errors, shown: errors.length,
                total: Math.max(errors.length, Number(status.pullErrors || 0)), fresh: fresh};
        });
}

function totals(folders) {
    return (folders || []).reduce(function (sum, folder) {
        sum.files += Number((folder.status || {}).globalFiles || 0);
        sum.bytes += Number((folder.status || {}).globalBytes || 0);
        return sum;
    }, {files: 0, bytes: 0});
}

// Omarchy's bar tooltip.
function barTooltip(service) {
    if (syncthingMissing(service)) return "Syncthing: Syncthing is not installed";
    if (serviceStopped(service)) return "Syncthing: Syncing stopped";
    if (iconVariant(service) === "sync" && service.online) return "Syncthing: Sync in progress...";
    return "Syncthing: " + service.summaryText;
}

function iconVariant(state) {
    var phase = state.phase || "", lifecycle = state.lifecycle || {};
    if (phase.indexOf("core-") === 0) return "notify";
    if (state.canControlService && lifecycle.active === false) return "pause";
    if (phase === "starting") return "sync";
    if (!state.online || phase === "error") return "notify";
    // A folder that waits for the user does not resolve by itself.
    if (state.folderProblemCount > 0 || state.outOfSyncFolderCount > 0) return "notify";
    if (state.syncingFolderCount > 0 || state.busy) return "sync";
    return "default";
}

function offerKey(offer) {
    return JSON.stringify([String(offer.folderId), String(offer.deviceId)]);
}

// Omarchy's words for a request whose folder is already here: accepting it
// shares that folder instead of adding one.
function offerHelp(offer, by) {
    return offer.existing ? "This folder already exists here.\nAccepting shares it with " + by + "." : "";
}

function offerOptions(offers, deviceName) {
    return (offers || []).map(offer => ({id: offerKey(offer),
        label: offer.label || offer.folderId,
        description: offer.folderId,
        trailing: "(by " + deviceName(offer.deviceId) + ")",
        info: offerHelp(offer, deviceName(offer.deviceId)), offer: offer}));
}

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

// Omarchy's words for a device in the list.
function deviceStateHelp(state) {
    return state === "CONNECTED" ? "CONNECTED · Available" : state === "PAUSED" ? "PAUSED · Connections disabled"
        : state === "UNKNOWN" ? folderStateHelp(state) : state;
}

// Omarchy's card words and colours (ii roles: success, warning, danger, muted).
function folderName(folder) {
    var trimmed = String(folder.path || "").replace(/\/+$/, "");
    if (String(folder.path || "").charAt(0) === "/" && trimmed === "")
        return "/";
    return trimmed.split("/").pop() || String(folder.label || folder.id || "Unnamed folder");
}

function hasErrors(folder) {
    // Decided by the core: files that only wait for a device are none.
    return !!(folder && folder.status && folder.status.problem);
}

function folderStatus(folder, fresh, active, rescanning) {
    if (!folder || !fresh) return "UNKNOWN";
    if (folder.paused) return "UNLINKED";
    var s = folder.status || {};
    // One unreadable file must not hide a whole download.
    if (hasErrors(folder) && s.state !== "syncing") return "ERROR";
    // Set by the core for an idle folder that still differs from the cluster:
    // it is not syncing, it waits for the user or for a device.
    var syncing = !s.outOfSync && s.needTotalItems > 0 || s.state === "syncing" || !!active;
    if (rescanning || String(s.state).indexOf("scan") === 0)
        return syncing ? "SCAN+SYNC" : "SCANNING";
    if (syncing) return "SYNCING";
    if (s.outOfSync) return s.outOfSync === "waiting" ? "WAITING" : "OUT OF SYNC";
    return s.state === "idle" ? "SYNCED" : "UNKNOWN";
}

function folderStateHelp(state) {
    return state + " · " + ({SYNCED: "Up to date", LINKED: "Newly linked", SYNCING: "Applying changes",
        SCANNING: "Rescanning local files", "SCAN+SYNC": "Rescanning and syncing", UNLINKED: "Syncing paused",
        ERROR: "Needs attention", "OUT OF SYNC": "Waits for your decision",
        WAITING: "No connected device has the data"}[state] || "Status unavailable");
}

function folderStateRole(state) {
    if (state === "SYNCED") return "success";
    if (state === "ERROR") return "danger";
    if (["UNLINKED", "SCANNING", "SCAN+SYNC", "SYNCING", "OUT OF SYNC", "WAITING"].indexOf(state) >= 0) return "warning";
    return "muted";
}

function fileCount(value) { return (value || 0) + (Number(value) === 1 ? " file" : " files"); }

function folderMeta(folder, fresh, localDeviceId, rescanning) {
    if (!folder) return "";
    var s = folder.status || {};
    var suffix = folder.label && folder.label !== folderName(folder) ? " · " + folder.label : "";
    // Syncthing reports 0 files for a paused folder, which would look like a loss.
    if (!fresh && !folder.paused) return "Last reported: " + fileCount(s.globalFiles) + " · " + bytes(s.globalBytes) + suffix;
    if (hasErrors(folder))
        return (s.error || ((s.errors || [])[0] || {}).error || "Folder needs attention") + suffix;
    if (folder.paused) return "Syncing paused" + suffix;
    if (rescanning || String(s.state).indexOf("scan") === 0) return "Scanning local changes" + suffix;
    if (s.outOfSync === "override") return "Remote changes · override in Web UI" + suffix;
    if (s.outOfSync === "revert") return "Local changes · revert in Web UI" + suffix;
    if (s.outOfSync === "waiting")
        return s.needTotalItems + " item" + (s.needTotalItems === 1 ? "" : "s") + " remaining · no device has "
            + (s.needTotalItems === 1 ? "it" : "them") + suffix;
    if (s.needTotalItems > 0 || s.state === "syncing")
        return s.needTotalItems + " item" + (s.needTotalItems === 1 ? "" : "s") + " remaining"
            + (s.needBytes > 0 ? " · " + bytes(s.needBytes) : "") + suffix;
    var localOnly = !(folder.devices || []).some(d => d.id && d.id !== localDeviceId);
    return fileCount(s.globalFiles) + " · " + (localOnly ? "local only" : bytes(s.globalBytes));
}

function deviceStatus(device, fresh) {
    if (!device) return "";
    return !fresh ? "UNKNOWN" : device.paused ? "PAUSED" : device.connected ? "CONNECTED" : "DISCONNECTED";
}

function deviceStateRole(state) {
    return state === "CONNECTED" ? "success" : state === "PAUSED" ? "warning" : "muted";
}

// Omarchy's choice between the saved preference and systemd's autostart state.
function driftDecision(config, lifecycle) {
    var unit = String(lifecycle && lifecycle.unitFileState || "");
    var active = String(lifecycle && lifecycle.activeState || "");
    if (config === unit || (unit !== "enabled" && unit !== "disabled") || (active !== "active" && active !== "inactive"))
        return null;
    var preferred = active === "active" ? "enabled" : "disabled";
    var system = {side: "system", value: config, label: (config === "enabled" ? "Enable" : "Disable") + " systemd autostart"};
    var host = {side: "config", value: unit, label: "Set Syncthing config to " + unit};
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

// Omarchy's header line: a stopped service says so instead of an error.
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
    return String(service.actionError || (!serviceStopped(service) && !syncthingMissing(service) ? service.lastError : "") || "");
}

// Omarchy's header colours: only the expected states are quiet.
function connectionRole(service) {
    return serviceError(service) ? "danger" : syncthingMissing(service) ? "warning" : "muted";
}

function connectionMessage(service) {
    if (syncthingMissing(service))
        return "Syncthing is not installed. Open More for help.";
    if (serviceStopped(service))
        return "Syncing stopped";
    return service.online ? "" : String(service.summaryText || "Syncthing unavailable");
}

// Omarchy's list fields show their selection, or a placeholder when empty.
function selectionSummary(options, ids, empty) {
    var names = (options || []).filter(row => (ids || []).indexOf(row.id) >= 0).map(row => row.label);
    return names.length ? names.join(", ") : empty;
}
