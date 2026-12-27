// "TUI (beta)" and "GUI (beta)" in Omarchy's footer start Syncshell's own
// programs, and the panel stays open beside them.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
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

function start(missing) {
  const launched = [], context = vm.createContext({ programs, missingCommands: missing, launched, appStarted: false, appWarning: "old", checks: 0,
    Quickshell: { execDetached: args => launched.push(args.join(" ")) } });
  const rename = source => source.replace(/^    function (start|installed)\(/gm, "    function $1(");
  vm.runInContext(["installed", "start"].map(name => rename(lift(apps, name))).join("")
    + "started = () => { appStarted = true }; apps = { start, installed, programs, check() { checks++ } };"
    + lift(panel, "startApp") + lift(panel, "appHelp"), context);
  return context;
}

test("each button starts its program detached and through omarchy's launcher", () => {
  const context = start([]);
  context.startApp("tui");
  context.startApp("gui");
  assert.deepEqual(context.launched, ["omarchy-launch-tui syncshell-tui", "uwsm-app -- syncshell-gui"]);
  assert.deepEqual([context.appStarted, context.appWarning, context.appHelp("gui")], [true, "", ""]);
});

test("a program that is not there is named instead of failing silently", () => {
  const context = start(["syncshell-gui"]);
  context.startApp("gui");
  assert.deepEqual([context.launched.length, context.appStarted, context.appWarning, context.checks],
    [0, false, "syncshell-gui is not installed.", 1]);
  assert.equal(context.appHelp("tui"), "");
  context.startApp("tui");
  assert.deepEqual([context.launched.length, context.appWarning], [1, ""]);
  // Missing is a warning, not an error, see docs/status-colors.md.
  assert.match(read("ui/Header.qml"), /text: root\.controller\.appWarning\s+textFormat: Text\.PlainText\s+color: root\.warning/);
});

test("the look for the programs names the missing ones", () => {
  const script = apps.match(/"sh", "-c", '([^']+)'/)[1];
  assert.equal(execFileSync("sh", ["-c", script, "sh", "sh", "no-such-program", "cat"], { encoding: "utf8" }), "no-such-program\n");
  assert.match(panel, /if \(opened\) {\s+appWarning = "";\s+apps\.check\(\);/);
});

test("the commands stand in one place", () => {
  for (const file of globSync("**/*.{qml,js}", { cwd: base }).filter(name => !name.endsWith("AppController.qml")))
    assert.doesNotMatch(read(file), /syncshell-(tui|gui)/, file);
});

test("both buttons are bright and reached by keys beside Web UI", () => {
  assert.match(footer, /keyboardRows: \[\[webUiButton, tuiButton, guiButton\],/);
  for (const [app, label] of [["tui", "TUI (beta)"], ["gui", "GUI (beta)"]])
    assert.ok(footer.replace(/\s+/g, " ").includes(`AppButton { id: ${app}Button app: "${app}" text: "${label}" }`), label);
  const button = footer.match(/component AppButton: [^]*?\n    }\n/)[0];
  assert.match(button, /tooltipText: root\.controller\.appHelp\(app\)/);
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
