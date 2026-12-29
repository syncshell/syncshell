.pragma library

function localFilePath(value) {
    var path = String(value || "");
    if (path.indexOf("file:") !== 0)
        return path;
    var url = new URL(path);
    if (url.protocol !== "file:" || (url.hostname && url.hostname !== "localhost"))
        return "";
    return decodeURIComponent(url.pathname);
}

// Only the start is trimmed: the core refuses a name that ends in a space,
// without it another directory would be taken.
function resolveFolderPath(value, homePath) {
    var path = String(value || "").replace(/^\s+/, "");
    if (path === "~")
        return homePath;
    if (path.indexOf("~/") === 0)
        return homePath + path.slice(1);
    if (path.charAt(0) === "/" || !homePath)
        return path;
    return homePath + "/" + path;
}

// As Omarchy opens its settings: the editor in a terminal, or the desktop's
// file handler when neither is found. A missing file starts from the template.
function editorCommand(path, template) {
    var script = '[ -e "$1" ] || [ -z "$2" ] || { mkdir -p "${1%/*}" && printf "%s" "$2" > "$1"; }\n'
        + 'terminal=$(command -v xdg-terminal-exec || command -v "${TERMINAL:-}" || command -v foot || command -v kitty || command -v alacritty || command -v ghostty)\n'
        + 'editor=${VISUAL:-${EDITOR:-nvim}}; editor=${editor%% *}\n'
        + 'if [ -n "$terminal" ] && command -v "$editor" >/dev/null; then exec "$terminal" -e "$editor" "$1"; fi\n'
        + 'exec xdg-open "$1"';
    return ["sh", "-c", script, "sh", String(path), String(template || "")];
}

// A command in the shell's own terminal; `terminal` holds its words up to where
// the command goes. Without one, or when it is not there, any that is found.
function terminalCommand(terminal, args) {
    var words = Array.from(terminal || []).map(String);
    var script = 'own=$1; shift\n'
        + 'if [ "$own" -gt 0 ] && command -v "$1" >/dev/null; then exec "$@"; fi\n'
        + 'shift "$own"\n'
        + 'exec "$(command -v xdg-terminal-exec || command -v "${TERMINAL:-}" || command -v foot || command -v kitty || command -v alacritty || command -v ghostty)" -e "$@"';
    return ["sh", "-c", script, "sh", String(words.length)].concat(words, args);
}

// One command or a full path, as the settings name the TUI and the GUI.
function isAppCommand(value) {
    return /^(~?\/.*[^\/]|[^\/\s]+)$/.test(String(value));
}
