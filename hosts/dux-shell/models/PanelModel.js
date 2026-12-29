.pragma library

// Omarchy names folders by their directory; the configured label follows in the meta line.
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

function folderName(folder) {
    var path = String(folder.path || "");
    var trimmed = path.replace(/\/+$/, "");
    if (path.charAt(0) === "/" && trimmed === "")
        return "/";
    return trimmed.split("/").pop() || String(folder.label || folder.id || "Unnamed folder");
}

function matchesSearch(label, query) {
    var text = String(label || "").toLowerCase();
    var needle = String(query || "").trim().toLowerCase();
    var position = 0;
    for (var index = 0; index < needle.length; index++) {
        position = text.indexOf(needle[index], position);
        if (position < 0)
            return false;
        position++;
    }
    return true;
}

// Fuzzy on names like Omarchy; IDs, paths and addresses need a substring, as
// a fuzzy hit is almost certain in a 56-character device ID.
function matchesOption(option, query) {
    var needle = String(query || "").trim().toLowerCase();
    return [option.label, option.keywords].some(function (text) {
        return matchesSearch(text, query);
    }) || [option.value, option.description].some(function (text) {
        return String(text || "").toLowerCase().indexOf(needle) >= 0;
    });
}

function folderGroup(folder, fresh) {
    if (!fresh)
        return "unknown";
    if (folder.paused)
        return "paused";
    var status = folder.status || {};
    if (status.problem)
        return "errors";
    if (status.outOfSync)
        return status.outOfSync === "waiting" ? "active" : "errors";
    if (status.state === "syncing" || String(status.state).indexOf("scan") === 0
            || status.needTotalItems > 0)
        return "active";
    return status.state === "idle" ? "ready" : "unknown";
}



function folderOptions(folders, fresh, groups, sort, presentation) {
    var rows = (folders || []).map(function (folder) {
        var status = folder.status || {};
        return {
            value: folder.id,
            label: folderName(folder),
            keywords: String(folder.label || ""),
            description: String(folder.path || ""),
            group: folderGroup(folder, fresh),
            status: presentation ? presentation(folder) : folderStatus(folder, fresh),
            // A failed file keeps its mark while others still sync.
            statusRole: folderGroup(folder, fresh) === "errors" && hasErrors(folder) ? "error"
                : folderStateRole(presentation ? presentation(folder) : folderStatus(folder, fresh)),
            help: stateHelp(presentation ? presentation(folder) : folderStatus(folder, fresh))
        };
    }).filter(function (row) {
        return !groups || groups.indexOf(row.group) >= 0;
    });
    rows.sort(function (left, right) {
        var priority = sort === "active" || sort === "errors" ? sort : "";
        if (priority && (left.group === priority) !== (right.group === priority))
            return left.group === priority ? -1 : 1;
        var a = left.label.toLowerCase();
        var b = right.label.toLowerCase();
        return a < b ? -1 : a > b ? 1
            : left.value < right.value ? -1 : left.value > right.value ? 1 : 0;
    });
    return rows;
}

function deviceStatus(device, fresh) {
    if (!device)
        return "";
    return !fresh ? "UNKNOWN"
        : device.paused ? "PAUSED" : device.connected ? "CONNECTED" : "DISCONNECTED";
}

// Omarchy's state colours as DMS Theme roles: green when settled, yellow
// while moving or paused, red on errors, muted when unknown or away.
function folderStateRole(state) {
    if (state === "SYNCED" || state === "LINKED")
        return "success";
    if (state === "ERROR")
        return "error";
    if (["UNLINKED", "SCANNING", "SCAN+SYNC", "SYNCING", "OUT OF SYNC", "WAITING"].indexOf(state) >= 0)
        return "warning";
    return "onSurfaceVariant";
}

function deviceStateRole(state) {
    return state === "CONNECTED" ? "success" : state === "PAUSED" ? "warning" : "onSurfaceVariant";
}

// Omarchy's activity colours: cyan syncing (DMS info), red removing, green upload.
function activityRole(action) {
    return action === "removing" ? "error" : action === "upload" ? "success" : "info";
}

function deviceOptions(devices, fresh) {
    return (devices || []).map(function (device) {
        return {
            value: device.id,
            label: String(device.name || device.id),
            description: String(device.address || device.id),
            status: deviceStatus(device, fresh),
            statusRole: deviceStateRole(deviceStatus(device, fresh)),
            // Omarchy's hover text for the status tag.
            help: deviceStateHelp(deviceStatus(device, fresh))
        };
    });
}

// One that is gone leaves none selected: with the first one instead, the next
// click would hit the wrong folder or device.
function retainedSelection(rows, selectedId) {
    return !rows.length ? "" : selectedId || rows[0].id;
}

function toggled(ids, id) {
    var result = ids.slice();
    var index = result.indexOf(id);
    if (index < 0)
        result.push(id);
    else
        result.splice(index, 1);
    return result;
}

function removedShares(originalIds, draftIds) {
    return originalIds.filter(function (id) { return draftIds.indexOf(id) < 0; });
}

function bytes(value) {
    var number = Math.max(0, Number(value || 0));
    var units = ["B", "KiB", "MiB", "GiB", "TiB"];
    var unit = 0;
    while (number >= 1024 && unit < units.length - 1) {
        number /= 1024;
        unit++;
    }
    return (unit === 0 ? String(Math.round(number)) : number.toFixed(number >= 10 ? 0 : 1))
        + " " + units[unit];
}

function totals(folders) {
    var result = { files: 0, bytes: 0 };
    for (var index = 0; index < folders.length; index++) {
        var status = folders[index].status || {};
        result.files += Number(status.globalFiles || 0);
        result.bytes += Number(status.globalBytes || 0);
    }
    return result;
}

function sidePlacement(screenWidth, mainX, mainWidth, sideWidth, gap, clearance) {
    var left = mainX - clearance >= sideWidth + gap;
    var right = screenWidth - clearance - mainX - mainWidth >= sideWidth + gap;
    if (left && (!right || mainX + mainWidth / 2 >= screenWidth / 2))
        return "left";
    return right ? "right" : "stack";
}

// The side form is its own surface beside the popout, top-aligned with the
// row that opened it as in Omarchy, and kept inside the usable screen area.
function sideWindowPlacement(screenWidth, screenHeight, popout, formWidth, formHeight, rowY, gap, clearance, usableTop, barBelow) {
    var side = sidePlacement(screenWidth, popout.x, popout.width, formWidth, gap, clearance);
    var x = side === "left" ? popout.x - gap - formWidth
        : side === "right" ? popout.x + popout.width + gap
        : Math.max(clearance, popout.x + (popout.width - formWidth) / 2);
    var y = Math.max(usableTop, Math.min(screenHeight - (barBelow || clearance) - formHeight, popout.y + rowY));
    return { side: side, x: x, y: y };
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
function deviceStateHelp(state) {
    return { PAUSED: "PAUSED · Connections disabled", CONNECTED: "CONNECTED · Available" }[state] || state;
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
    var suffix = folder.label && folder.label !== folderName(folder) ? " · " + folder.label : "";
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
function folderActive(folder, fresh, activity) {
    return !!(folder && fresh && activity && activity.folderId === folder.id && activity.detail);
}

function remoteShare(folder, device, fresh) {
    var member = (folder.devices || []).find(d => d.id === device.id);
    return fresh && device.connected && !device.paused && member ? member.remoteState || "unknown" : "unknown";
}
function remoteShareDescription(state) {
    return ({ valid: "Remote share confirmed", paused: "Remote folder paused",
        notSharing: "Remote is not sharing back" })[state] || "Remote acceptance unconfirmed";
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
// Omarchy's confirmation wording; the DMS dialog only supplies the chrome.
function confirmText(action, target) {
    var text = confirmWording(action, target || {});
    return { title: text.title, message: text.message, confirm: text.confirm,
        cancel: text.cancel || "Cancel", styled: text.styled === true };
}

// Omarchy's folder prompts bold the label; user text must not become markup.
function escapeStyled(value) {
    return String(value || "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}
// Omarchy's words for a request whose folder is already here: accepting it
// shares that folder instead of adding one.
function offerHelp(offer, by) {
    return offer.existing ? "This folder already exists here.\nAccepting shares it with " + by + "." : "";
}

function folderPrompt(verb, label) {
    return verb + " the folder <b>" + escapeStyled(label) + "</b>?";
}

function confirmWording(action, t) {
    if (action === "app.command")
        return { title: t.title, message: t.text + "\n\n" + t.copy + "\n\nMore about it:", confirm: t.button, cancel: "Close" };
    // A device without a name goes by its short ID; the full one overflows.
    var name = t.name || t.label || String(t.deviceId || t.id || "").split("-")[0];
    if (action === "folder.add-existing")
        return { title: "Create directory?", message: "Create " + t.path + " and add the folder?",
            confirm: "Create and add" };
    if (action === "folder.forget")
        return { title: folderPrompt("Forget", folderName(t)), styled: true, confirm: "Forget",
            message: "This removes only its Syncthing configuration. The directory and data files will not be deleted. "
                + (t.markerName === ".stfolder" ? "Syncthing will also attempt to remove its internal .stfolder marker. " : "")
                + "Rejoining the same remote folder requires this exact Folder ID: " + t.id };
    if (action === "folder.pause")
        return { title: folderPrompt("Unlink", folderName(t)), styled: true, confirm: "Unlink",
            message: "Syncthing will pause synchronization. Its configuration and local files remain.\nFolder ID: " + t.id };
    if (action === "folder.resume")
        return { title: folderPrompt("Link", folderName(t)), styled: true, confirm: "Link",
            message: "Syncthing will resume synchronization for this folder.\nFolder ID: " + t.id };
    if (action === "folder.share-offer")
        return { title: "Share the folder <b>" + escapeStyled(t.folderName || t.folderId) + "</b> with " + escapeStyled(t.deviceName || name) + "?",
            styled: true, confirm: "Share",
            message: "Folder ID " + t.folderId + " already exists here under folder label " + (t.folderLabel || t.folderId) + "." };
    if (action === "device.remove")
        return { title: "Remove <b>" + escapeStyled(name) + "</b> from this device?", styled: true, confirm: "Remove device",
            message: "Folder sharing with it will be removed locally. Local folders and files remain.\nThe other device is unchanged." };
    if (action === "device.dismiss-pending")
        return { title: "Dismiss pending request from <b>" + escapeStyled(name) + "</b>?", styled: true, message: "It can reappear if the device connects again.",
            confirm: "Dismiss request", cancel: "Keep request" };
    return { title: "Reject folder request for <b>" + escapeStyled(t.label || t.folderId) + "</b>" + (t.deviceName ? " (by " + escapeStyled(t.deviceName) + ")" : "") + "?", styled: true,
        message: "The folder is not added, and this device will not offer it again.",
        confirm: "Reject request", cancel: "Keep request" };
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
    return serviceError(service) ? "error" : syncthingMissing(service) ? "warning" : "onSurfaceVariant";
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
