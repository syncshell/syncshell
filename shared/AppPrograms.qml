import QtQuick
import Quickshell
import Quickshell.Io
import "Paths.js" as Paths

// The programs beside the panel: Syncshell's own or others from the settings.
// Which command each one is, how it starts and where it comes from stands only
// here. A shell adds its terminal and its way to start a window.
QtObject {
    id: root

    readonly property string homePath: Quickshell.env("HOME")
    // The shell's own terminal, up to where the command goes; [] looks for one.
    property var terminal: []
    // What the shell puts in front of a window program.
    property var windowPrefix: []
    // Installs the web view the GUI needs, where mise is there as well;
    // without it the user is told what to install.
    property string installWebView: ""
    // Removes packages by name; without it only the file is shown.
    property string dropPackages: ""
    property var copyText: text => Quickshell.clipboardText = text
    property var terminalCommand: (name, args) => Paths.terminalCommand(terminal, args)
    readonly property var programs: ({
            tui: {
                title: "TUI (beta)",
                command: "syncshell-tui",
                repository: "https://github.com/syncshell/syncshell-tui",
                needs: installWebView ? "" : "mise",
                packages: "mise",
                install: "mise use -g github:syncshell/syncshell-tui",
                remove: "mise unuse -y -g github:syncshell/syncshell-tui"
            },
            gui: {
                title: "GUI (beta)",
                command: "syncshell-gui",
                repository: "https://github.com/syncshell/syncshell-gui",
                needs: installWebView ? "" : "WebKitGTK 6.0 and mise",
                packages: "mise webkitgtk-6.0",
                install: installWebView + "mise use -g github:syncshell/syncshell-gui",
                remove: "mise unuse -y -g github:syncshell/syncshell-gui"
            }
        })
    // An error would close the terminal together with its own explanation;
    // being closed (129 to 143) is none. No braces around variables: systemd
    // would fill them in on the way.
    readonly property string terminalScript: '"$1"; case $? in 0|129|130|137|143) ;; *) printf "\\n%s stopped with an error. Press Return to close." "$(basename -- "$1")"; read -r _;; esac'
    // From the settings file: "default", a command or a path.
    property var commands: ({
            tui: "default",
            gui: "default"
        })
    // Programs that the last look did not find; empty until it is done.
    property var missing: []
    // The files of the found ones.
    property var files: ({})
    // One line per program: its name, then its file if it is there.
    // Many sessions do not search the folders where mise puts programs, and
    // mise keeps the link of one that was still running when removed.
    readonly property string lookupScript: 'PATH="$PATH:$HOME/.local/bin:${MISE_DATA_DIR:-$HOME/.local/share/mise}/shims"; for name do case $name in */*) file=$name; [ -f "$file" ] && [ -x "$file" ] || file=;; *) file=$(command -v -- "$name");; esac; case $file in */mise/shims/*) "$(readlink -f -- "$file")" which "${file##*/}" >/dev/null 2>&1 || file=;; esac; printf "%s\\t%s\\n" "$name" "$file"; done'
    property string _checked: ""
    property bool _again: false
    property bool _announce: false
    property var _afterLook: []

    // A path from the settings file leads nowhere.
    signal pathMissing(string name)
    // A window program gave up right after its start.
    signal stopped(string message)

    function isDefault(name) {
        return commands[name] === "default";
    }

    function target(name) {
        return isDefault(name) ? programs[name].command : String(commands[name]).replace(/^~(?=\/)/, homePath);
    }

    function found(name) {
        return missing.indexOf(target(name)) < 0;
    }

    // Syncshell's own program, also while the settings name another one.
    function defaultFound(name) {
        return missing.indexOf(programs[name].command) < 0;
    }

    // The command that takes it away the way it came, or "" if nobody knows.
    function removal(name) {
        var file = files[programs[name].command] || "";
        if (/\/mise\//.test(file))
            return programs[name].remove;
        return dropPackages && /^\/usr\/(?!local\/)/.test(file) ? dropPackages + " $(pacman -Qoq " + file + ")" : "";
    }

    // What to run to install a program, or to remove the one that is there.
    function commandWindow(name) {
        var app = programs[name];
        var removes = defaultFound(name);
        // Arch has both under these names; elsewhere the user knows better.
        var arch = !!app.needs && !!files.pacman;
        var command = removes ? removal(name) : (arch ? "sudo pacman -S --needed " + app.packages + " && " : "") + app.install;
        var text = !command ? "Syncshell does not know how it was installed. The program is here:" : !removes && app.needs && !arch ? "Install " + app.needs + " with your package manager, then run this in a terminal:" : "Run this in a terminal:";
        return {
            title: (removes ? "Remove " : "Install ") + app.title,
            text: text,
            copy: command || files[app.command] || "",
            button: command ? "Copy command" : "Copy path",
            notice: command ? "Command copied. Run it in a terminal." : "Path copied.",
            repository: app.repository
        };
    }

    function help(name) {
        if (found(name))
            return "";
        if (isDefault(name))
            return programs[name].command + " is not installed. Click to see how to install it.";
        return "Couldn't find " + commands[name] + ". Is there a typo in the settings file?";
    }

    function check() {
        if (lookup.running) {
            _again = true;
            return;
        }
        var names = Object.keys(programs);
        // Set here: a binding would still hold the commands before this change.
        lookup.command = ["sh", "-c", lookupScript, "sh", "pacman"].concat(names.map(name => programs[name].command), names.map(target));
        lookup.running = true;
    }

    function launch(name, file) {
        var command = file.split("/").pop();
        if (name === "gui")
            windowProgram.createObject(root, {
                file: file,
                name: command
            });
        else
            Quickshell.execDetached(terminalCommand(command, ["sh", "-c", terminalScript, "sh", file]));
    }

    // A window that never appears explains nothing. Later errors are for the
    // program itself to tell, and being closed is none.
    function failedToStart(code, milliseconds) {
        return milliseconds < 10000 && [0, 129, 130, 137, 143].indexOf(code) < 0;
    }

    // Looks again first: the program may have come or gone since.
    function start(name, done) {
        _afterLook = _afterLook.concat([function () {
                var there = found(name);
                // The very file: a starter may search other places by name.
                if (there)
                    launch(name, files[target(name)]);
                done(there);
            }]);
        check();
    }

    function looked(text) {
        var there = ({});
        text.split("\n").filter(line => line !== "").forEach(function (line) {
            var parts = line.split("\t");
            there[parts[0]] = parts[1];
        });
        files = there;
        missing = Object.keys(there).filter(name => there[name] === "");
        if (_again) {
            _again = false;
            Qt.callLater(check);
            return;
        }
        var waiting = _afterLook;
        _afterLook = [];
        waiting.forEach(next => next());
        if (_announce)
            Object.keys(programs).filter(name => !isDefault(name) && !found(name)).forEach(name => pathMissing(name));
        _announce = false;
    }

    // Every save hands over the commands again; only new ones are news.
    onCommandsChanged: {
        var now = JSON.stringify(commands);
        if (now === _checked)
            return;
        _announce = _checked !== "";
        _checked = now;
        check();
    }

    // The shell in between is what ends with the panel, not the program. Its
    // output goes nowhere: a closed pipe could end it.
    property Component windowProgram: Component {
        Process {
            property string file
            property string name
            property real began: Date.now()
            command: ["sh", "-c", '"$@" </dev/null >/dev/null 2>&1; exit $?', "sh"].concat(root.windowPrefix, file)
            running: true
            onExited: function (code) {
                if (root.failedToStart(code, Date.now() - began))
                    root.stopped(name + " stopped with an error. Run it in a terminal to see why.");
                destroy();
            }
        }
    }

    property Process lookup: Process {
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: root.looked(text)
        }
    }
}
