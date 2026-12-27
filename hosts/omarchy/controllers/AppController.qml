import QtQuick
import Quickshell
import Quickshell.Io

// Syncshell's own programs beside the panel. Which command each one is and how
// it starts stands only here, as they may still move into the plugin.
QtObject {
    id: root

    readonly property var programs: ({
            // Omarchy's launchers put both into a unit of their own, so they
            // outlive a restart of the shell.
            tui: {
                command: "syncshell-tui",
                launch: ["omarchy-launch-tui", "syncshell-tui"]
            },
            gui: {
                command: "syncshell-gui",
                launch: ["uwsm-app", "--", "syncshell-gui"]
            }
        })
    // Commands that the last look did not find; empty until it is done.
    property var missingCommands: []

    signal started

    function installed(name) {
        return missingCommands.indexOf(programs[name].command) < 0;
    }

    function check() {
        lookup.running = true;
    }

    function start(name) {
        if (!installed(name))
            return false;
        Quickshell.execDetached(programs[name].launch);
        started();
        return true;
    }

    property Process lookup: Process {
        command: ["sh", "-c", 'for name do command -v -- "$name" >/dev/null || echo "$name"; done', "sh"].concat(Object.keys(root.programs).map(name => root.programs[name].command))
        stdout: StdioCollector {
            onStreamFinished: root.missingCommands = text.split("\n").filter(name => name !== "")
        }
    }
}
