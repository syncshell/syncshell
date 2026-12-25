.pragma library

// What the notice says once an action is through.
function successText(action, args, target) {
    var label = target || args.folderId || args.deviceId || "Syncthing";
    var descriptions = {
        "folder.pause": "Paused " + label,
        "folder.resume": "Resumed " + label,
        "folder.forget": "Forgot " + label + "; files were kept",
        "folder.add-existing": "Added " + label,
        "folder.set-sharing": "Updated sharing for " + label,
        "device.add": "Added " + label,
        "device.remove": "Removed " + label + "; files were kept",
        "device.pause": "Paused " + label,
        "device.resume": "Resumed " + label,
        "device.remove-folder-shares": "Removed " + (args.folderIds || []).length + ((args.folderIds || []).length === 1 ? " share" : " shares") + " from " + label + "; files were kept",
        "device.dismiss-pending": "Dismissed invitation from " + label,
        "folder.dismiss-pending": "Dismissed " + label + " from " + (args.pendingDeviceId || ""),
        "webui.remove-profile": "Restored default UI; owned profiles removed",
        "lifecycle.start": "Started Syncthing",
        "lifecycle.stop": "Stopped Syncthing",
        "lifecycle.enable": "Enabled Syncthing on login",
        "lifecycle.disable": "Disabled Syncthing on login"
    };
    return descriptions[action] || "Updated " + label;
}
