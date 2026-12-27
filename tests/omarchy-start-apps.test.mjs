// "TUI (beta)" and "GUI (beta)" in Omarchy's footer start Syncshell's own
// programs, and the panel stays open beside them.
import assert from "node:assert/strict";
import { globSync, readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import test from "node:test";
import vm from "node:vm";

const base = fileURLToPath(new URL("../hosts/omarchy/", import.meta.url));
const read = path => readFileSync(base + path, "utf8");
const apps = read("controllers/AppController.qml"), panel = read("controllers/PanelController.qml");
const popup = read("ui/SyncshellPanelPopup.qml"), footer = read("ui/FooterActions.qml");
const lift = (source, name) => source.match(new RegExp(`\n    function ${name}\\([^]*?\n    }\n`))[0];
const programs = vm.runInNewContext(apps.match(/programs: (\({[^]*?\n        }\))/)[1].replace(/^\s*\/\/.*$/gm, ""));

// The controller with its last look answered at once.
function start(missing, commands = { tui: "default", gui: "default" }) {
  const launched = [], context = vm.createContext({ programs, commands, homePath: "/home/me", missing: [], files: {}, appCommandName: "", launched, appStarted: false, appWarning: "old",
    _again: false, _announce: false, _afterLook: [], flagged: [], Qt: {}, Quickshell: { execDetached: args => launched.push(args.join(" ")) } });
  const names = ["isDefault", "target", "found", "defaultFound", "removal", "help", "start", "looked"];
  vm.runInContext(names.map(name => lift(apps, name)).join("")
    + `pathMissing = name => flagged.push(name); check = () => looked(Object.keys(programs).flatMap(name => [programs[name].command, target(name)])
      .map(name => name + "\\t" + (${JSON.stringify(missing)}.includes(name) ? "" : name.startsWith("/") ? name : "/found/" + name)).join("\\n"));`
    + `apps = { ${names.join(", ")}, programs };` + lift(panel, "startApp") + lift(panel, "appHelp") + lift(panel, "appFound"), context);
  return context;
}

test("each button starts its program detached and through omarchy's launcher", () => {
  const context = start([]);
  context.startApp("tui");
  context.startApp("gui");
  assert.deepEqual(context.launched, ["omarchy-launch-tui /found/syncshell-tui", "uwsm-app -- /found/syncshell-gui"]);
  assert.deepEqual([context.appStarted, context.appWarning, context.appHelp("gui")], [true, "", ""]);
});

test("the settings file can name another program", () => {
  const context = start(["/opt/gone"], { tui: "~/bin/my tui", gui: "/opt/gone" });
  context.startApp("tui");
  assert.deepEqual(context.launched, ["omarchy-launch-tui /home/me/bin/my tui"]);
  context.startApp("gui");
  assert.equal(context.launched.length, 1);
  assert.equal(context.appWarning, "Couldn't find /opt/gone. Is there a typo in the settings file?");
  assert.equal(context.appCommandName, "", "a typo needs no installation");
  assert.deepEqual([context.appFound("tui"), context.appFound("gui")], [true, false]);
});

test("a program that is not there is named instead of failing silently", () => {
  const context = start(["syncshell-gui"]);
  context.startApp("gui");
  // A click shows how to install it, right there.
  assert.deepEqual([context.launched.length, context.appStarted, context.appWarning, context.appCommandName], [0, false, "", "gui"]);
  assert.equal(context.appHelp("gui"), "syncshell-gui is not installed. Click to see how to install it.");
  assert.equal(context.appHelp("tui"), "");
  context.startApp("tui");
  assert.deepEqual([context.launched.length, context.appWarning], [1, ""]);
  // Missing is a warning, not an error, see docs/status-colors.md.
  assert.match(read("ui/Header.qml"), /text: root\.controller\.appWarning\s+textFormat: Text\.PlainText\s+color: root\.warning/);
});

test("the panel looks for the programs again whenever it opens", () => {
  assert.match(panel, /if \(opened\) {\s+appWarning = "";\s+if \(apps\)\s+apps\.check\(\);/);
});

test("the commands stand in one place", () => {
  for (const file of globSync("**/*.{qml,js}", { cwd: base }).filter(name => !name.endsWith("AppController.qml")))
    assert.doesNotMatch(read(file), /syncshell-(tui|gui)/, file);
});

test("both buttons are reached by keys beside Web UI, dim but not dead without their program", () => {
  assert.match(footer, /keyboardRows: \[\[webUiButton, tuiButton, guiButton, rescanAllButton, settingsButton\]\]/);
  for (const [app, label] of [["tui", "TUI (beta)"], ["gui", "GUI (beta)"]])
    assert.ok(footer.replace(/\s+/g, " ").includes(`AppButton { id: ${app}Button app: "${app}" text: "${label}" }`), label);
  const button = footer.match(/component AppButton: [^]*?\n    }\n/)[0];
  assert.match(button, /tooltipText: root\.controller\.appHelp\(app\)/);
  assert.match(button, /foreground: root\.controller\.appFound\(app\) \? root\.controller\.foreground : root\.controller\.dim/);
  assert.doesNotMatch(button, /canActivate|enabled:|closeRequested/);
});

test("the panel steps aside until something in it needs the keyboard, and stops when it closes", () => {
  const expression = name => popup.match(new RegExp(`property bool ${name}: (.+)`))[1];
  const state = (controller, body = {}) => {
    const root = { controller: { appStarted: true, ...controller } };
    const context = { root, confirmationOpen: false, folderOverview: {}, remoteDevices: {}, ...body };
    context.keyboardNeeded = !!vm.runInNewContext(expression("keyboardNeeded"), context);
    return vm.runInNewContext(expression("stepAside"), context);
  };
  assert.equal(state({}), true);
  assert.equal(state({ appStarted: false }), false);
  for (const open of ["addOpen", "folderShareOpen", "settingsMenuOpen", "removalConfirmOpen", "settingsMigrationOpen", "serviceStateDialogOpen"])
    assert.equal(state({ [open]: true }), false, open);
  assert.equal(state({}, { confirmationOpen: true }), false);
  assert.equal(state({}, { folderOverview: { popupOpen: true } }), false);
  for (const open of ["popupOpen", "addOpen", "acceptOpen", "foldersOpen"])
    assert.equal(state({}, { remoteDevices: { [open]: true } }), false, open);
  // Omarchy 4.5 has no such switch; the panel must still load there.
  assert.match(popup, /if \("yielding" in root\)\s+root\["yielding"\] = stepAside/);
  assert.match(panel, /} else {\s+appStarted = false;\s+persistFolderView\(\);/);
});

test("the settings menu offers to install what is missing and to remove what is there", () => {
  const rows = missing => {
    const apps = { programs, defaultFound: name => !missing.includes(programs[name].command) };
    return vm.runInNewContext(`(() => ${panel.match(/settingsRows: ({[^]*?\n    })/)[1]})()`, { apps });
  };
  assert.deepEqual(Array.from(rows(["syncshell-gui"]), row => row.title), ["Open settings file", "Cleanly remove Syncthing plugin",
    "Remove TUI (beta)", "Install GUI (beta)", "Back [q/Esc]"]);
  // A line above the two and one below.
  assert.deepEqual(Array.from(rows([]), row => !!row.separatorBefore), [false, false, true, false, true]);
  for (const name of ["tui", "gui"])
    assert.ok(programs[name].install && programs[name].remove && programs[name].repository.startsWith("https://github.com/syncshell/"), name);
});

test("the settings file names the programs, and older files need not", () => {
  const model = vm.createContext({});
  vm.runInContext(read("models/SettingsModel.js").replace(".pragma library", ""), model);
  const template = read("config/settings.toml"), older = template.replace(/\n\[apps\][^]*/, "\n");
  const commands = raw => { const parsed = model.parse(raw); return parsed.error || { ...parsed.appCommands }; };
  assert.deepEqual(commands(template), { tui: "default", gui: "default" });
  assert.notEqual(older, template);
  assert.deepEqual(commands(older), { tui: "default", gui: "default" });
  assert.deepEqual(commands(older + '[apps]\ngui_command = "~/my apps/gui"\n'), { tui: "default", gui: "~/my apps/gui" });
  for (const wrong of ["", "bin/tui", "/opt/", "two words"])
    assert.equal(commands(`${older}[apps]\ntui_command = "${wrong}"\n`), "tui_command must be default, a command, or a full path", wrong);
  assert.match(commands(older + '[apps]\nother = "x"\n'), /^Unknown setting apps\.other/);
});

test("an installed app is removed the way it came", () => {
  const context = start([]);
  const removal = place => { context.files = { "syncshell-tui": place }; return context.removal("tui"); };
  assert.equal(removal("/home/me/.local/share/mise/shims/syncshell-tui"), "mise unuse -g github:syncshell/syncshell-tui");
  assert.equal(removal("/usr/bin/syncshell-tui"), "omarchy pkg drop $(pacman -Qoq /usr/bin/syncshell-tui)");
  assert.equal(removal("/home/me/.local/bin/syncshell-tui"), "", "somebody's own file");
  const shown = (missing, files) => vm.runInNewContext(`(() => ${panel.match(/appCommand: ({[^]*?\n    })/)[1]})()`,
    { appCommandOpen: true, appCommandName: "tui", apps: { programs, files, defaultFound: () => !missing, removal: () => "" } });
  assert.deepEqual([shown(true, {}).title, shown(true, {}).copy], ["Install TUI (beta)", programs.tui.install]);
  const own = shown(false, { "syncshell-tui": "/home/me/.local/bin/syncshell-tui" });
  assert.deepEqual([own.title, own.copy, own.button], ["Remove TUI (beta)", "/home/me/.local/bin/syncshell-tui", "Copy path"]);
});
