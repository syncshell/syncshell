import "../../../shared"

// Omarchy's launchers put a program into a unit of its own, so it outlives a
// restart of the shell.
AppPrograms {
    terminalCommand: (name, args) => ["omarchy-launch-tui", "--app-id=org.omarchy." + name, "--title=" + name].concat(args)
    windowPrefix: ["uwsm-app", "--"]
    // Omarchy does not bring the web view along.
    installWebView: "omarchy pkg add webkitgtk-6.0 && "
    dropPackages: "omarchy pkg drop"
}
