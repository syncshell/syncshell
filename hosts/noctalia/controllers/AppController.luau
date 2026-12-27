-- The programs beside the panel, as in shared/AppPrograms.qml: Syncshell's own
-- or others from the settings, with Noctalia's ways to start them.
local Apps = {}

Apps.order = { "tui", "gui" }
Apps.programs = {
    tui = {
        title = "TUI (beta)",
        command = "syncshell-tui",
        repository = "https://github.com/syncshell/syncshell-tui",
        needs = "mise",
        packages = "mise",
        install = "mise use -g github:syncshell/syncshell-tui",
        remove = "mise unuse -y -g github:syncshell/syncshell-tui",
    },
    gui = {
        title = "GUI (beta)",
        command = "syncshell-gui",
        repository = "https://github.com/syncshell/syncshell-gui",
        needs = "WebKitGTK 6.0 and mise",
        packages = "mise webkitgtk-6.0",
        install = "mise use -g github:syncshell/syncshell-gui",
        remove = "mise unuse -y -g github:syncshell/syncshell-gui",
    },
}

-- One line per program: its name, then its file if it is there.
-- Many sessions do not search the folders where mise puts programs, and mise
-- keeps the link of one that was still running when removed.
Apps.lookupScript = [[PATH="$PATH:$HOME/.local/bin:${MISE_DATA_DIR:-$HOME/.local/share/mise}/shims"; for name do case $name in */*) file=$name; [ -f "$file" ] && [ -x "$file" ] || file=;; *) file=$(command -v -- "$name");; esac; case $file in */mise/shims/*) "$(readlink -f -- "$file")" which "${file##*/}" >/dev/null 2>&1 || file=;; esac; printf "%s\t%s\n" "$name" "$file"; done]]
-- An error would close the terminal together with its own explanation; being
-- closed (129 to 143) is none.
Apps.terminalScript = [["$1"; case $? in 0|129|130|137|143) ;; *) printf "\n%s stopped with an error. Press Return to close." "$(basename -- "$1")"; read -r _;; esac]]
-- Waits ten seconds for a program that gives up right after its start. It has a
-- session of its own, so it outlives this shell and the host.
Apps.windowScript = [[setsid "$1" </dev/null >/dev/null 2>&1 & n=0
while [ $n -lt 50 ] && kill -0 $! 2>/dev/null; do sleep 0.2; n=$((n+1)); done
kill -0 $! 2>/dev/null || wait $!]]

local function quoted(text)
    return "'" .. string.gsub(text, "'", "'\\''") .. "'"
end

local function setting(host, name)
    local value = host.getConfig(name .. "Command")
    return value ~= nil and value ~= "" and value or "default"
end

function Apps.isDefault(host, name)
    return setting(host, name) == "default"
end

function Apps.target(host, name)
    if Apps.isDefault(host, name) then return Apps.programs[name].command end
    return (string.gsub(setting(host, name), "^~/", function() return (host.getenv("HOME") or "") .. "/" end))
end

-- Calls back with the files by name: "" for a program that is not there.
function Apps.check(host, callback)
    local args = { "sh", "-c", Apps.lookupScript, "sh", "pacman" }
    for _, name in Apps.order do
        table.insert(args, Apps.programs[name].command)
        table.insert(args, Apps.target(host, name))
    end
    host.runAsync(args, function(reply)
        local files = {}
        for name, file in string.gmatch(reply.stdout or "", "([^\t\n]+)\t([^\n]*)") do files[name] = file end
        callback(files)
    end)
end

function Apps.found(host, files, name)
    return files[Apps.target(host, name)] ~= ""
end

-- Syncshell's own program, also while the settings name another one.
function Apps.defaultFound(files, name)
    return files[Apps.programs[name].command] ~= ""
end

function Apps.help(host, files, name)
    if Apps.found(host, files, name) then return "" end
    if Apps.isDefault(host, name) then
        return Apps.programs[name].command .. " is not installed. Click to see how to install it."
    end
    return "Couldn't find " .. setting(host, name) .. ". Is there a typo in the settings file?"
end

-- What to run to install a program, or to remove the one that is there.
function Apps.commandWindow(files, name)
    local app = Apps.programs[name]
    local file = files[app.command] or ""
    local removes = Apps.defaultFound(files, name)
    -- Arch has both under these names; elsewhere the user knows better.
    local arch = (files.pacman or "") ~= ""
    local command = (arch and "sudo pacman -S --needed " .. app.packages .. " && " or "") .. app.install
    if removes then command = string.find(file, "/mise/", 1, true) and app.remove or nil end
    return {
        title = (removes and "Remove " or "Install ") .. app.title,
        text = not command and "Syncshell does not know how it was installed. The program is here:"
            or not removes and not arch and "Install " .. app.needs .. " with your package manager, then run this in a terminal:"
            or "Run this in a terminal:",
        copy = command or file,
        button = command and "Copy command" or "Copy path",
        notice = command and "Command copied. Run it in a terminal." or "Path copied.",
        repository = app.repository,
    }
end

local closed = { [0] = true, [129] = true, [130] = true, [137] = true, [143] = true }

-- Calls back with a message if the program gives up right away.
function Apps.launch(host, name, file, failed)
    if name == "tui" then
        if not host.runInTerminal("set -- " .. quoted(file) .. "; " .. Apps.terminalScript) then failed("No terminal found") end
        return
    end
    host.runAsync({ "sh", "-c", Apps.windowScript, "sh", file }, function(reply)
        if not reply.timedOut and not closed[reply.exitCode] then
            failed((string.gsub(file, "^.*/", "")) .. " stopped with an error. Run it in a terminal to see why.")
        end
    end, 15000)
end

return Apps
