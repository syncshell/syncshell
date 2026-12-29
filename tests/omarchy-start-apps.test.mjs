// "TUI" and "GUI" in Omarchy's footer start Syncshell's own
// programs, and the panel stays open beside them.
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { chmodSync, globSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { fileURLToPath } from "node:url";
import test from "node:test";
import vm from "node:vm";

const base = fileURLToPath(new URL("../hosts/omarchy/", import.meta.url));
const read = path => readFileSync(base + path, "utf8");
const apps = readFileSync(fileURLToPath(new URL("../shared/AppPrograms.qml", import.meta.url)), "utf8");
const own = read("controllers/AppController.qml"), panel = read("controllers/PanelController.qml");
const popup = read("ui/SyncshellPanelPopup.qml"), footer = read("ui/FooterActions.qml");
const lift = (source, name) => source.match(new RegExp(`\n    function ${name}\\([^]*?\n    }\n`))[0];
const set = name => vm.runInNewContext("(" + own.match(new RegExp(`\n    ${name}: (.+)`))[1] + ")");
const programs = vm.runInNewContext(apps.match(/programs: (\({[^]*?\n        }\))/)[1], { installWebView: set("installWebView") });

const script = name => vm.runInNewContext(apps.match(new RegExp(`${name}Script: ('.*')`))[1]);

// The controller with its last look answered at once.
function start(missing, commands = { tui: "default", gui: "default" }) {
  const launched = [], context = vm.createContext({ programs, commands, homePath: "/home/me", missing: [], files: {}, appCommandName: "", launched, appStarted: false, appWarning: "old", terminalScript: script("terminal"), terminalCommand: set("terminalCommand"), dropPackages: set("dropPackages"), root: null, windowProgram: { createObject: (parent, values) => launched.push(["window", values.file]) },
    _again: false, _announce: false, _afterLook: [], flagged: [], Qt: {}, Quickshell: { execDetached: args => launched.push(Array.from(args)) } });
  const names = ["isDefault", "target", "found", "defaultFound", "removal", "commandWindow", "help", "launch", "failedToStart", "start", "looked"];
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
  assert.deepEqual(context.launched, [
    ["omarchy-launch-tui", "--app-id=org.omarchy.syncshell-tui", "--title=syncshell-tui", "sh", "-c", script("terminal"), "sh", "/found/syncshell-tui"],
    ["window", "/found/syncshell-gui"]]);
  assert.deepEqual([context.appStarted, context.appWarning, context.appHelp("gui")], [true, "", ""]);
});

test("the settings file can name another program", () => {
  const context = start(["/opt/gone"], { tui: "~/bin/my tui", gui: "/opt/gone" });
  context.startApp("tui");
  assert.equal(context.launched[0].at(-1), "/home/me/bin/my tui");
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
  for (const file of globSync("**/*.{qml,js}", { cwd: `${base}..` }))
    assert.doesNotMatch(read(`../${file}`), /syncshell-(tui|gui)|mise (un)?use/, file);
});

test("both buttons are reached by keys beside Web UI, dim but not dead without their program", () => {
  assert.match(footer, /keyboardRows: \[\[webUiButton, tuiButton, guiButton, rescanAllButton, settingsButton\]\]/);
  for (const [app, label] of [["tui", "T"], ["gui", "G"]])
    assert.ok(footer.replace(/\s+/g, " ").includes(`AppButton { id: ${app}Button app: "${app}" keyText: "[${label}]" text: "UI" }`), label);
  const button = footer.match(/component AppButton: [^]*?\n    }\n/)[0];
  assert.match(button, /tooltipText: root\.controller\.appHelp\(app\)/);
  assert.match(button, /foreground: root\.controller\.appFound\(app\) \? root\.controller\.foreground : root\.controller\.dim/);
  assert.doesNotMatch(button, /canActivate|enabled:|closeRequested/);
  assert.match(button, /onClicked: root\.controller\.startApp\(app\)/);
  for (const [key, app] of [["t", "tui"], ["g", "gui"]])
    assert.match(popup, new RegExp(`key === "${key}"\\)\\s+root\\.controller\\.startApp\\("${app}"\\)`), "the key does what the click does");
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
  assert.equal(removal("/home/me/.local/share/mise/shims/syncshell-tui"), "mise unuse -y -g github:syncshell/syncshell-tui");
  assert.equal(removal("/usr/bin/syncshell-tui"), "omarchy pkg drop $(pacman -Qoq /usr/bin/syncshell-tui)");
  assert.equal(removal("/home/me/.local/bin/syncshell-tui"), "", "somebody's own file");
  const shown = (missing, files) => {
    context.files = files;
    context.missing = missing ? ["syncshell-tui"] : [];
    return context.commandWindow("tui");
  };
  assert.deepEqual([shown(true, {}).title, shown(true, {}).copy], ["Install TUI (beta)", programs.tui.install]);
  const own = shown(false, { "syncshell-tui": "/home/me/.local/bin/syncshell-tui" });
  assert.deepEqual([own.title, own.copy, own.button], ["Remove TUI (beta)", "/home/me/.local/bin/syncshell-tui", "Copy path"]);
});

test("a program that stops with an error says so", () => {
  const folder = mkdtempSync(`${tmpdir()}/syncshell-apps-`), tool = (name, body) => {
    writeFileSync(`${folder}/${name}`, `#!/bin/sh\n${body}\n`);
    chmodSync(`${folder}/${name}`, 0o755);
    return `${folder}/${name}`;
  };
  const run = file => spawnSync("sh", ["-c", script("terminal"), "sh", file], { encoding: "utf8", input: "\n" }).stdout.trim();
  try {
    assert.equal(run(tool("my tool", "echo no config file; exit 3")), "no config file\n\nmy tool stopped with an error. Press Return to close.");
    assert.deepEqual([run(tool("quits", "echo bye")), run(tool("killed", "kill -TERM $$"))], ["bye", ""]);
    // The terminal gets its command through systemd, which fills in ${...}.
    assert.doesNotMatch(script("terminal"), /\${/);
  } finally {
    rmSync(folder, { recursive: true });
  }
  const { failedToStart } = start([]);
  assert.deepEqual([failedToStart(254, 90), failedToStart(1, 60000), failedToStart(0, 90), failedToStart(143, 90)], [true, false, false, false]);
  // Desktop messages appear behind the open panel, so it repeats this one.
  assert.match(panel, /target: root\.apps\s+function onStopped\(message\) {\s+if \(root\.opened\)\s+root\.appWarning = message;/);
});

test("the project page opens by click and by Return on it", () => {
  assert.match(popup, /onLinkOpened: root\.controller\.openAppPage\(\)/);
  assert.match(popup, /if \(appCommandDialog\.linkSelected\)\s+root\.controller\.openAppPage\(\);\s+else if \(appCommandDialog\.confirming\)/);
  assert.match(panel, /function openAppPage\(\) {\s+if \(appCommand\)\s+Qt\.openUrlExternally\(appCommand\.repository\);/);
});
