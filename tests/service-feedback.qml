import QtQuick
import Quickshell
import "../shared"

// What a click on Refresh shows, and an error that no longer holds.
ShellRoot {
    id: root
    property bool begun: false
    property real clicked: 0

    function fail(message) {
        console.error(message);
        service.core.terminate();
        Qt.exit(1);
    }

    function connection(online) {
        service.core.snapshot = Object.assign({}, service.core.snapshot, {
            connection: {
                online: online
            }
        });
    }

    function begin() {
        if (begun)
            return;
        begun = true;
        connection(false);
        if (service.rescanFolder("docs") || service.actionError !== "Syncthing must be online" || service.rescanAllShown)
            return fail("an action without a connection was not refused");
        connection(true);
        if (service.actionError !== "")
            return fail("the refusal stayed after the connection came back");
        clicked = Date.now();
        if (!service.refreshByHand() || !service.refreshShown)
            fail("the click on Refresh is not visible");
    }

    AdapterService {
        id: service
        onOnlineChanged: if (online)
            Qt.callLater(root.begin)
        onRefreshingChanged: if (!refreshing && root.clicked && !refreshShown)
            root.fail("the answer ended the feedback at once")
        onActionNoticeChanged: {
            if (actionNotice === "" || !root.clicked)
                return;
            if (actionNotice !== "Syncthing status refreshed" || Date.now() - root.clicked < feedbackMinimum - 100 || refreshShown)
                return root.fail("wrong end of a refresh: " + actionNotice);
            console.log("service feedback tests passed");
            service.core.terminate();
            Qt.exit(0);
        }
    }

    Timer {
        interval: 8000
        running: true
        onTriggered: root.fail("service feedback test timed out")
    }
}
