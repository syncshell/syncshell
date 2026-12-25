// The same situation reads and behaves the same in every shell. A shell that
// differs needs its reason beside its text here.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import vm from "node:vm";

const read = path => readFileSync(new URL(`../${path}`, import.meta.url), "utf8");
const one = (source, pattern) => {
  const found = source.match(pattern);
  assert.ok(found, `not found: ${pattern}`);
  return found[1] ?? found[0];
};
const run = (code, values) => vm.runInContext(code, vm.createContext(values));

// What the core reports, as far as these texts depend on it.
const service = { targetMatch: true, canControl: true, canStart: false, active: true };
const starting = { connection: { phase: "starting", online: false },
  installation: { available: true }, lifecycle: service };

// Dux, Caelestia and Illogical share the service; their models pick the line.
function sharedShell(host) {
  const source = read("shared/AdapterService.qml");
  const model = vm.createContext({});
  vm.runInContext(read(`hosts/${host}/models/PanelModel.js`).replace(/^\.pragma library\n/, ""), model);
  return state => {
    const values = { ...state, online: state.connection.online, phase: state.connection.phase,
      core: { protocolReady: true, lastError: "" }, canControlService: true, actionError: "",
      folderCount: 0, folderProblemCount: 0, syncingFolderCount: 0 };
    values.lastError = run(one(source, /property string lastError: (.+)/), values);
    values.summaryText = run(one(source, /^    function summary\(\) {[^]*?^    }/m) + "; summary()", values);
    const error = model.serviceError(values);
    return { text: error || model.connectionMessage(values), calm: !error };
  };
}

function omarchy(state) {
  const panel = read("hosts/omarchy/OmarchyPanel.qml");
  const values = { ...state, phase: state.connection.phase, online: state.connection.online,
    installationState: state.installation.available ? "existing" : "missing",
    serviceAvailable: state.lifecycle.targetMatch, serviceActive: state.lifecycle.active,
    folderProblemCount: 0, syncingFolderCount: 0, recoveryWarning: "", serviceStateWarning: "",
    lastError: state.connection.error?.message || "" };
  values.summaryText = run(one(read("hosts/omarchy/OmarchyService.qml"),
    /^    function summary\(\) {[^]*?^    }/m) + "; summary()", values);
  const controller = { syncthing: values, folderPickerError: "",
    managedStop: values.serviceAvailable && !values.serviceActive };
  const block = name => run(`(function () ${one(panel, new RegExp(`property string ${name}: ({[^]*?^    })`, "m"))})()`,
    controller);
  const error = block("visibleError"), text = block("visibleWarning");
  const quiet = run(one(read("hosts/omarchy/ui/Header.qml"), /color: (root\.controller\.managedStop.+?) \? /),
    { root: { controller, syncthing: values } });
  return { text: error || text, calm: !error && !!quiet };
}

// Luau does not run here: only that the header has the line for the phase.
function noctalia(phase) {
  return one(read("hosts/noctalia/ui/Header.luau"),
    new RegExp(`connection\\.phase == "${phase}" then warning = "([^"]+)"`));
}

const shells = { omarchy, "dux-shell": sharedShell("dux-shell"), caelestia: sharedShell("caelestia"),
  "illogical-impulse": sharedShell("illogical-impulse") };

for (const [name, say] of Object.entries(shells))
  test(`${name}: a service that was just started is no error`, () =>
    assert.deepEqual(say(starting), { text: "Syncthing is starting", calm: true }));

test("noctalia: a service that was just started is no error", () => {
  assert.equal(noctalia("starting"), "Syncthing is starting");
  assert.match(read("hosts/noctalia/ui/Header.luau"), /local quiet = .*connection\.phase == "starting"/);
});

const missing = { connection: { phase: "error", online: false,
  error: { message: "could not connect to Syncthing" } }, installation: { available: false },
  lifecycle: { targetMatch: false, canControl: false, canStart: false, active: false } };
const openMore = "Syncthing is not installed. Open More for installation help.";
test("a missing Syncthing is named at the top of every panel", () => {
  // Omarchy can install it from there.
  assert.equal(omarchy(missing).text, "Syncthing is not installed. Open More to install it.");
  for (const host of ["dux-shell", "caelestia", "illogical-impulse"])
    assert.equal(shells[host](missing).text, openMore, host);
  assert.equal(one(read("hosts/noctalia/ui/Header.luau"), /if missing then warning = "([^"]+)"/), openMore);
});

test("a start that failed is still an error everywhere", () => {
  const failed = { ...starting, connection: { phase: "error", online: false,
    error: { message: "could not connect to Syncthing" } } };
  for (const say of Object.values(shells))
    assert.deepEqual(say(failed), { text: "could not connect to Syncthing", calm: false });
});

test("refresh is off in every shell until Syncthing is connected", () => {
  const usable = {
    omarchy: /text: "Refresh Sync\.status"[^]*?canActivate: (.+)/,
    "dux-shell": /text: "Refresh Sync\.status"[^]*?enabled: (.+)/,
    caelestia: /caption: "Refresh Sync\.status"[^]*?disabled: (.+)/,
    "illogical-impulse": /text: "Refresh Sync\.status"[^]*?enabled: (.+)/,
  };
  for (const [host, pattern] of Object.entries(usable)) {
    const expression = one(read(`hosts/${host}/ui/FooterActions.qml`), pattern);
    const on = online => {
      const service = { online, busy: false, canRefresh: true };
      const value = !!run(expression, { root: { service, refreshFeedbackTimer: { running: false },
        controller: { service, syncthing: service, busy: false, blocked: false } } });
      return host === "caelestia" ? !value : value;
    };
    assert.deepEqual([on(false), on(true)], [false, true], host);
  }
  assert.match(read("hosts/noctalia/controllers/PanelController.luau"),
    /function Controller:canRefresh\(\)[^]*?return \(self\.snapshot\.connection or {}\)\.online == true/);
});

test("the installation hint under More is the same", () => {
  const hint = "Install Syncthing with your package manager.";
  const texts = {
    // Omarchy installs Syncthing itself, but does not remove it.
    omarchy: "Installs through Omarchy. Removal is manual.",
    "dux-shell": hint, caelestia: hint, "illogical-impulse": hint, noctalia: hint,
  };
  for (const [host, text] of Object.entries(texts))
    assert.equal(one(read(`hosts/${host}/ui/BodyMore.${host === "noctalia" ? "luau" : "qml"}`),
      /"(Installs? [^"]*(?:package manager|Omarchy)[^"]*)"/), text, host);
});
