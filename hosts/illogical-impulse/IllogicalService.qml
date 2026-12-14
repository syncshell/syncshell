import QtQuick
import "../../shared" as Shared
import "../../shared/Paths.js" as Paths
import "models/PanelModel.js" as Model

Shared.AdapterService {
    id: root
    property bool active: false
    property bool monochromeIcon: true
    desktopAuthorized: true
    profilePolicy: ({
            authorized: true,
            owner: "illogical-impulse",
            bundle: bundleRoot + "/webui"
        })
    core.desiredRunning: active

    property Timer noticeTimer: Timer {
        interval: 10000
        onTriggered: root.actionNotice = ""
    }
    onActionNoticeChanged: if (actionNotice) noticeTimer.restart()
    // A failed action leaves nothing pending, so its message expires like a
    // notice. Lasting conditions are reported through the connection instead.
    property Timer errorTimer: Timer {
        interval: 10000
        onTriggered: root.actionError = ""
    }
    onActionErrorChanged: if (actionError) errorTimer.restart()

    function folderArguments(value) {
        var path = Paths.resolveFolderPath(value.path, homePath);
        return {
            folderId: String(value.folderId || "").trim(),
            path: path,
            // Omarchy derives an empty label from the directory name.
            label: String(value.label || "").trim() || Model.basename(path),
            deviceIds: (value.deviceIds || []).slice(),
            pendingDeviceId: String(value.pendingDeviceId || ""),
            createDirectory: value.createDirectory === true
        };
    }

    onActiveChanged: {
        if (active)
            core.start();
        else
            core.terminate();
    }
}
