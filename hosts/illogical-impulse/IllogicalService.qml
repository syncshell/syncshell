import QtQuick
import "../../shared" as Shared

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

    onActiveChanged: {
        if (active)
            core.start();
        else
            core.terminate();
    }
}
