import QtQuick
import Quickshell
import "../shared"

// The core cannot start until Syncthing has a configuration. Nobody presses
// Refresh here: the service has to find out by itself.
ShellRoot {
    id: root

    property bool exhausted: false

    AdapterService {
        id: service
        probeIntervalSeconds: 1
    }

    Timer {
        interval: 25
        repeat: true
        running: true
        onTriggered: {
            if (!root.exhausted) {
                if (service.core.restartAttempts < service.core.maxRestartAttempts || service.core.desiredRunning)
                    return;
                root.exhausted = true;
                Quickshell.execDetached(["/usr/bin/touch", Quickshell.env("SYNCSHELL_RECOVERY_MARKER")]);
            } else if (service.online) {
                service.core.terminate();
                stopped.restart();
                stop();
            }
        }
    }

    Timer {
        id: stopped
        interval: 1500
        onTriggered: {
            if (service.core.running) {
                console.error("a core that was stopped on purpose came back");
                Qt.exit(1);
                return;
            }
            console.log("core retry test passed");
            Qt.exit(0);
        }
    }

    Timer {
        interval: 10000
        running: true
        onTriggered: {
            console.error("the core was not started again");
            service.core.terminate();
            Qt.exit(1);
        }
    }
}
