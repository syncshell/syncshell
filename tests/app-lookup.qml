import QtQuick
import Quickshell
import "../hosts/omarchy/controllers"

// The look for the TUI and the GUI with real files: found, gone, not
// executable, a directory, and a wrong path saved in the settings. Then the
// start of a window program that fails, ends or stays.
ShellRoot {
    id: root

    property int step: 0
    property var flagged: []
    property var messages: []
    readonly property string home: Quickshell.env("HOME")

    AppController {
        id: apps
        onPathMissing: function (name) {
            root.flagged = root.flagged.concat([name]);
        }
        onStopped: function (message) {
            root.messages = root.messages.concat([message]);
        }
    }

    function check(actual, expected, message) {
        if (JSON.stringify(actual) === JSON.stringify(expected))
            return;
        console.error(message + ": " + JSON.stringify(actual));
        Qt.exit(1);
        throw new Error(message);
    }

    function use(tui, gui) {
        apps.commands = {
            tui: tui,
            gui: gui
        };
    }

    function found() {
        return [apps.found("tui"), apps.found("gui"), apps.defaultFound("tui")];
    }

    Timer {
        interval: 50
        running: true
        repeat: true
        onTriggered: {
            if (apps.lookup.running)
                return;
            switch (root.step++) {
            case 0:
                root.use("default", "default");
                break;
            case 1:
                root.check(root.found(), [true, false, true], "the default programs");
                root.check(root.flagged, [], "a missing default is no typo");
                root.check(apps.files["syncshell-tui"].split("/").pop(), "syncshell-tui", "where the program is");
                root.check(apps.removal("tui"), "", "a file of nobody's package");
                root.use(root.home + "/my apps/tool", "~/plain.txt");
                break;
            case 2:
                root.check(root.found(), [true, false, true], "a path with a space, and a file that is no program");
                root.check(root.flagged, ["gui"], "the wrong path is flagged once");
                root.use(root.home + "/my apps/tool", "~/plain.txt");
                break;
            case 3:
                root.check(root.flagged, ["gui"], "a save without a new path is no news");
                root.use(root.home + "/my apps", "sh");
                break;
            case 4:
                root.check(root.found(), [false, true, true], "a directory is no program, a command is");
                root.check(root.flagged, ["gui", "tui"], "the next wrong path");
                apps.check();
                apps.check();
                break;
            case 5:
                root.check(root.found(), [false, true, true], "two looks at once");
                root.use("~/mise/shims/active", "~/mise/shims/removed");
                break;
            case 6:
                root.check(root.found(), [true, false, true], "what mise removed is gone, though its link is there");
                apps.launch("gui", root.home + "/my apps/tool");
                apps.launch("gui", root.home + "/fails here");
                apps.launch("gui", root.home + "/stays");
                interval = 1000;
                break;
            case 7:
                root.check(root.messages, ["fails here stopped with an error. Run it in a terminal to see why."], "only the failing one is reported");
                console.log("app lookup tests passed");
                Qt.quit();
            }
        }
    }
}
