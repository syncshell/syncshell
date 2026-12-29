// The same situation reads and behaves the same in every shell. A shell that
// differs needs its reason beside its text here.
import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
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
const service = { authorized: true, targetMatch: true, canControl: true, canStart: false, active: true };
const starting = { connection: { phase: "starting", online: false },
  installation: { available: true }, lifecycle: service };

const lua = text => text.replace(/\bnot /g, "!").replace(/\band\b/g, "&&").replace(/\bor\b/g, "||")
  .replace(/\.\./g, "+").replace(/~=/g, "!=").replace(/([^!=])==([^=])/g, "$1===$2");

// Whether the panel may switch the service, by the shared service's own rule.
function mayControl(state) {
  const source = read("shared/AdapterService.qml");
  const values = { ...state, online: state.connection.online, lifecycleAuthorized: true };
  values.syncthingMissing = run(source.match(/property bool syncthingMissing: (.+)/)?.[1] ?? "false", values);
  return run(one(source, /property bool canControlService: ([^]+?)\n    readonly/), values);
}

// Dux, Caelestia and Illogical share the service; their models pick the line.
function sharedShell(host) {
  const source = read("shared/AdapterService.qml");
  const model = vm.createContext({});
  vm.runInContext(read(`hosts/${host}/models/PanelModel.js`).replace(/^\.pragma library\n/, ""), model);
  return state => {
    const values = { ...state, online: state.connection.online, phase: state.connection.phase,
      core: { protocolReady: true, lastError: "" }, canControlService: mayControl(state), actionError: "",
      folderCount: 0, folderProblemCount: 0, syncingFolderCount: 0 };
    values.lastError = run(one(source, /property string lastError: (.+)/), values);
    values.summaryText = run(one(source, /^    function summary\(\) {[^]*?^    }/m) + "; summary()", values);
    // The header takes its color from the role, by the shell's own name for it.
    const color = one(read(`hosts/${host}/ui/Header.qml`), /\b(?:color|tone): (.*Model\.connectionRole\(root\.service\).*)/);
    assert.doesNotMatch(color, /#|\?/, "a fixed color or a second rule");
    const role = model.connectionRole(values);
    return { text: model.serviceError(values) || model.connectionMessage(values),
      role: { onSurfaceVariant: "muted", danger: "error" }[role] ?? role };
  };
}

function omarchyService(state) {
  const source = read("hosts/omarchy/OmarchyService.qml"), controllable = state.lifecycle.canControl || state.lifecycle.canStart;
  const values = { installationState: state.connection.online || state.installation.available ? "existing" : "missing", core: { protocolReady: true },
    lifecyclePresentation: { available: state.lifecycle.targetMatch && controllable, controllable } };
  values.syncthingMissing = run(source.match(/property bool syncthingMissing: (.+)/)?.[1] ?? "false", values);
  for (const name of ["serviceAvailable", "canControlService"])
    values[name] = run(one(source, new RegExp(`property bool ${name}: (.+)`)), values);
  return { ...values, serviceActive: state.lifecycle.active, phase: state.connection.phase, online: state.connection.online,
    canUseRuntime: state.installation.available || state.connection.online };
}

function omarchy(state) {
  const panel = read("hosts/omarchy/controllers/PanelController.qml");
  const values = { ...state, ...omarchyService(state),
    folderProblemCount: 0, syncingFolderCount: 0, recoveryWarning: "", serviceStateWarning: "",
    lastError: state.connection.error?.message || "" };
  values.summaryText = run(one(read("hosts/omarchy/OmarchyService.qml"),
    /^    function summary\(\) {[^]*?^    }/m) + "; summary()", values);
  const controller = { syncthing: values, folderPickerError: "",
    managedStop: values.serviceAvailable && !values.serviceActive };
  const block = name => run(`(function () ${one(panel, new RegExp(`property string ${name}: ({[^]*?^    })`, "m"))})()`,
    controller);
  const error = block("visibleError"), text = block("visibleWarning");
  const quiet = run(one(read("hosts/omarchy/ui/Header.qml"), /color: (.*managedStop.+?) \? /),
    { root: { controller, syncthing: values } });
  return { text: error || text, role: error ? "error" : quiet ? "muted" : "warning" };
}

// Luau does not run here, but the header's conditions are simple enough to read
// as JavaScript.
function noctaliaSwitch(state) {
  const header = read("hosts/noctalia/ui/Header.luau"), { lifecycle } = state;
  const values = { lifecycle, missing: !state.connection.online && !state.installation.available,
    Model: { lifecycleAvailable: of => of.targetMatch && (of.canControl || of.canStart) } };
  values.canToggle = run(lua(one(header, /local canToggle = (.+)/)), values);
  values.managedStop = run(lua(one(header, /local managedStop = (.+)/)), values);
  return values;
}
function noctalia(state) {
  const header = read("hosts/noctalia/ui/Header.luau");
  const values = { ...noctaliaSwitch(state), connection: state.connection, actionRunning: false,
    controller: { status: { ready: true } } };
  const [first, ...rest] = [...header.matchAll(/^    (?:else)?if (.+) then warning = "([^"]+)"$/gm)];
  values.warning = [first, ...rest].find(([, condition]) => run(lua(condition.replace(/truncated\(.+?\)/, "false")), values))?.[2];
  const failure = run(lua(one(header, /local connectionFailure = (.+)/)), values);
  assert.match(header, /color = quiet and "on_surface_variant" or Palette\.roles\.warning/);
  return { text: failure || values.warning,
    role: failure ? "error" : run(lua(one(header, /local quiet = (.+)/)), values) ? "muted" : "warning" };
}

const shells = { omarchy, "dux-shell": sharedShell("dux-shell"), caelestia: sharedShell("caelestia"),
  "illogical-impulse": sharedShell("illogical-impulse"), noctalia };

for (const [name, say] of Object.entries(shells))
  test(`${name}: a service that was just started is no error`, () =>
    assert.deepEqual(say(starting), { text: "Syncthing is starting", role: "muted" }));

const missing = { connection: { phase: "error", online: false,
  error: { message: "could not connect to Syncthing" } }, installation: { available: false },
  lifecycle: { targetMatch: false, canControl: false, canStart: false, active: false } };
const openMore = "Syncthing is not installed. Open More for help.";
test("a missing Syncthing is named at the top of every panel", () => {
  // Its service file can outlive the program; that is not a stop on purpose.
  const leftover = { ...missing, lifecycle: { ...service, active: false, canStart: true } };
  for (const state of [missing, leftover])
    for (const [host, say] of Object.entries(shells))
      // Omarchy can install it from there.
      assert.deepEqual(say(state), { role: "warning", text: host === "omarchy"
        ? "Syncthing is not installed. Open More to install it." : openMore }, host);
});

test("a start that failed is still an error everywhere", () => {
  const failed = { ...starting, connection: { phase: "error", online: false,
    error: { message: "could not connect to Syncthing" } } };
  for (const say of Object.values(shells))
    assert.deepEqual(say(failed), { text: "could not connect to Syncthing", role: "error" });
});

test("a service that was stopped on purpose is quiet everywhere", () => {
  const stopped = { ...starting, connection: { phase: "error", online: false,
    error: { message: "could not connect to Syncthing" } },
    lifecycle: { ...service, active: false, canStart: true } };
  for (const say of Object.values(shells))
    assert.deepEqual(say(stopped), { text: "Syncing stopped", role: "muted" });
});

// Native Omarchy buttons ignore clicks without looking off; the shared one greys.
test('"[w]ebUI" is off in every shell until Syncthing is connected', () => {
  for (const [host, pattern] of Object.entries({
    omarchy: /keyText: "\[w\]"[^]*?canActivate: (.+)/,
    "dux-shell": /keyText: "\[w\]"[^]*?enabled: (.+)/,
    caelestia: /keyText: "\[w\]"[^]*?disabled: (.+)/,
    "illogical-impulse": /keyText: "\[w\]"[^]*?enabled: (.+)/,
  })) {
    const expression = one(read(`hosts/${host}/ui/FooterActions.qml`), pattern);
    const on = online => {
      const service = { online, busy: false };
      const value = !!run(expression, { root: { service, controller: { service, syncthing: service, busy: false, blocked: false } } });
      return host === "caelestia" ? !value : value;
    };
    assert.deepEqual([on(false), on(true)], [false, true], host);
  }
  assert.match(read("hosts/noctalia/ui/FooterActions.luau"),
    /"\[w\]", "ebUI", function\(\) controller:openWebUi\(\) end,\s+\(controller\.snapshot\.connection or {}\)\.online == true\)/);
});

test("w opens nothing in any shell until Syncthing is connected", () => {
  const press = (file, online) => {
    const opened = [], open = url => opened.push(url), body = one(read(file), /^    function openWebUi\([^]*?^    }/m);
    run(body + "openWebUi()", { online, baseUrl: "http://127.0.0.1:8384", desktopAuthorized: false, webUi: {},
      syncthing: { online, openWebUi: open }, Qt: { openUrlExternally: open } });
    return opened.length;
  };
  for (const file of ["shared/AdapterService.qml", "hosts/omarchy/controllers/PanelController.qml", "hosts/omarchy/OmarchyService.qml"])
    assert.deepEqual([press(file, false), press(file, true)], [0, 1], file);
  // Each shell's key goes through that function.
  for (const [host, key] of Object.entries({
    omarchy: /key === "w"\)\s+root\.controller\.openWebUi\(\)/,
    "dux-shell": /case Qt\.Key_W:[^]{0,80}?service\.openWebUi\(\)/,
    caelestia: /Qt\.Key_W\)\s+controller\.service\.openWebUi\(\)/,
    "illogical-impulse": /Qt\.Key_W\) host\.service\.openWebUi\(\)/,
  })) assert.match(read(`hosts/${host}/ui/SyncshellPanelPopup.qml`), key, host);
  assert.match(read("hosts/noctalia/NoctaliaPanel.luau"), /chord == "w" then controller:openWebUi\(\)/);
  assert.match(read("hosts/noctalia/controllers/PanelController.luau"),
    /function Controller:openWebUi\(\)\n[^\n]*\n    if not connection\.online then return end/);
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

test("an empty folder list is one line in every shell", () => {
  const none = "No folders configured.", unknown = "Folder status is unavailable.";
  for (const host of ["dux-shell", "caelestia"]) {
    const model = vm.createContext({});
    vm.runInContext(read(`hosts/${host}/models/PanelModel.js`).replace(/^\.pragma library\n/, ""), model);
    const line = (online, folders) => model.folderPlaceholder({ online, folders });
    assert.deepEqual([line(true, []), line(false, []), model.folderPlaceholder(null)], [none, unknown, unknown], host);
    // Filters and search never reach this: the list stays while there are folders.
    assert.deepEqual([line(true, [{ id: "a" }]), line(false, [{ id: "a" }])], ["", ""], host);
  }
  for (const file of ["omarchy/ui/BodyTabFolders.qml", "illogical-impulse/ui/BodyTabFolders.qml"])
    assert.match(read(`hosts/${file}`), new RegExp(`online \\? "${none}" : "${unknown}"`));
  assert.match(read("hosts/noctalia/ui/BodyTabFolders.luau"), new RegExp(`"${none}"\\s+or "${unknown}"`));
});

test("without folders the keyboard stays on something visible", () => {
  const lift = (source, name) => one(source, new RegExp(`^    function ${name}\\([^]*?^    }`, "m"));
  for (const empty of [true, false]) {
    const seen = [];
    const focus = name => ({ visible: true, enabled: true, forceActiveFocus: () => seen.push(name), focusTrigger: () => seen.push(name) });
    const tab = vm.createContext({ empty, selector: focus("list") });
    vm.runInContext(lift(read("hosts/dux-shell/ui/BodyTabFolders.qml"), "focusSelector"), tab);
    const dux = vm.createContext({ controller: { tab: "folders" }, foldersTab: { visible: true, focusSelector: () => tab.focusSelector() },
      devicesTab: {}, keySink: focus("panel") });
    const popup = read("hosts/dux-shell/ui/SyncshellPanelPopup.qml");
    vm.runInContext(lift(popup, "focusSelector") + lift(popup, "focusPanel") + "focusSelector()", dux);
    const caelestia = vm.createContext({ controller: { view: {} }, mainSelector: focus("list"), keySink: focus("panel"),
      root: { visible: true, hasForm: false, noFolders: empty }, Qt: { callLater: call => call() } });
    vm.runInContext(lift(read("hosts/caelestia/ui/SyncshellPanelPopup.qml"), "restore") + "restore('main')", caelestia);
    assert.deepEqual(seen, empty ? ["panel", "panel"] : ["list", "list"]);
  }
});

// The three rows under the title, as each shell writes them.
function rows(host, state) {
  const counts = { folderCount: 0, connectedDeviceCount: 0, deviceCount: 0 };
  const service = { ...counts, ...state }, tracked = { files: 0, bytes: 0 };
  const count = String, fileCount = value => `${value} ${value === 1 ? "file" : "files"}`, bytes = value => `${value} B`;
  if (host === "noctalia") {
    const header = read("hosts/noctalia/ui/Header.luau");
    const values = { connection: { online: state.online }, counts: {}, total: tracked, tostring: String, Model: { count, fileCount, bytes } };
    values.known = run(lua(one(header, /local known = (.+)/)), values);
    return ["Folders", "Devices", "Tracked"].map(label =>
      String(run(lua(one(header, new RegExp(`InfoPair\\.render\\("${label}", ([^]+?)\\)\\)\\n`))), values)));
  }
  const header = read(`hosts/${host}/ui/Header.qml`);
  const root = { service, syncthing: service, totals: tracked, controller: { tracked, trackedFiles: tracked.files, trackedBytes: tracked.bytes, fileCount, formatBytes: bytes } };
  root.connected = run(header.match(/property bool connected: (.+)/)?.[1] ?? "undefined", { service, syncthing: service });
  return ["Folders", "Devices", "Tracked"].map(label => run(
    one(header, new RegExp(`label: "${label}"\\n\\s+value: (.+)`)), { root, Model: { fileCount, bytes } }));
}

test("without a connection the header claims no numbers", () => {
  for (const host of Object.keys(shells)) {
    assert.deepEqual(rows(host, { online: false }), ["—", "—", "—"], host);
    // Connected with nothing set up, and one failed request in between.
    for (const fresh of [true, false])
      assert.deepEqual(rows(host, { online: true, connection: { fresh } }),
        ["0", "0 of 0 connected", "0 files · 0 B"], host);
  }
});

test("the device has its name and ID button once they are known, connected or not", () => {
  const lift = read("shared/AdapterService.qml").match(/^    function rememberIdentity\([^]*?^    }/m)[0];
  const service = vm.createContext({ knownDeviceId: "", knownDeviceName: "" });
  vm.runInContext(lift, service);
  const header = host => {
    const source = read(`hosts/${host}/ui/Header.qml`), chip = source.slice(source.indexOf("SharedWidgetIdCopyButton {"));
    const value = run(one(chip, /\bvalue: (.+)/), { root: { service } });
    const button = run(one(chip, /\bvisible: (.+)/), { value });
    return [run(one(source, /text: (.+"This device")/), { root: { service } }), button, value];
  };
  const hosts = ["dux-shell", "caelestia", "illogical-impulse"];
  for (const host of hosts) assert.deepEqual(header(host), ["This device", false, ""], host);
  service.rememberIdentity({ identity: { deviceId: "ME" }, devices: [{ id: "OTHER", name: "phone" }, { id: "ME", name: "desk" }] });
  // Stopped, restarted or crashed: the core knows nothing for a while.
  service.rememberIdentity({ identity: {}, devices: [] });
  service.rememberIdentity({});
  for (const host of hosts) assert.deepEqual(header(host), ["desk", true, "ME"], host);
  // Another instance does not inherit the name.
  service.rememberIdentity({ identity: { deviceId: "NEW" }, devices: [] });
  for (const host of hosts) assert.deepEqual(header(host), ["This device", true, "NEW"], host);
  // The two that did this before.
  assert.match(read("hosts/omarchy/ui/Header.qml"), /visible: root\.syncthing && root\.syncthing\.displayDeviceId !== ""/);
  assert.match(read("hosts/noctalia/ui/Header.luau"), /v\.knownDeviceName or "This device"[^]*deviceId and IdCopyButton\.render/);
});

const stoppedService = { ...starting, connection: { phase: "error", online: false,
  error: { message: "could not connect to Syncthing" } },
  lifecycle: { ...service, active: false, canStart: true } };
const leftoverService = { ...stoppedService, installation: { available: false } };

// [icon in the bar and the panel, switch shown, what `p` would start]
const controls = {
  omarchy(state) {
    const syncthing = { ...omarchyService(state), serviceActionRunning: false, toggled: 0, toggleService() { this.toggled++; } };
    const panel = read("hosts/omarchy/controllers/PanelController.qml"), header = read("hosts/omarchy/ui/Header.qml");
    const icon = run(`(function () ${one(panel, /property string iconVariant: ({[^]*?^    })/m)})()`, { syncthing, hasProblems: false, busy: false });
    run(one(panel, /^    function toggleSyncing\([^]*?^    }/m) + "toggleSyncing()", { syncthing });
    const shown = { serviceAvailable: run(one(header, /property bool serviceAvailable: (.+)/), { root: { syncthing } }) };
    return [icon, run(one(header, /visible: (header\.serviceAvailable)/), { header: shown }), syncthing.toggled];
  },
  noctalia(state) {
    const model = read("hosts/noctalia/models/PanelModel.luau"), header = read("hosts/noctalia/ui/Header.luau");
    const { canToggle, missing } = noctaliaSwitch(state);
    // The bar entry and the header both take the model's icon.
    for (const file of ["NoctaliaBarEntry.luau", "ui/Header.luau"])
      assert.match(read(`hosts/noctalia/${file}`), /local variant.* = Model\.indicator\(/);
    const chain = model.slice(model.indexOf('local variant = "default"'), model.indexOf('if variant == "sync" and syncInProgress'));
    const values = { status: { ready: true }, installation: state.installation, connection: state.connection, phase: state.connection.phase,
      serviceOff: !state.lifecycle.active, problems: 0, syncInProgress: false };
    const icon = [...chain.matchAll(/if (.+?) then (?:variant = |return )"(\w+)"/g)].find(([, condition]) => run(lua(condition), values))?.[2];
    assert.match(header, /\n    if canToggle then\n/);
    const key = read("hosts/noctalia/controllers/PanelController.luau").match(/^function Controller:toggleService\(\)[^]*?^end/m)[0];
    const guarded = /not \(self\.snapshot\.connection or {}\)\.online and Model\.syncthingMissing\(self\.status, self\.snapshot\) then return end/.test(key);
    return [icon, canToggle, missing && guarded ? 0 : 1];
  },
};
for (const host of ["dux-shell", "caelestia", "illogical-impulse"]) controls[host] = state => {
  const model = vm.createContext({});
  vm.runInContext(read(`hosts/${host}/models/PanelModel.js`).replace(/^\.pragma library\n/, ""), model);
  const started = [], own = { ...state, phase: state.connection.phase, online: state.connection.online, canControlService: mayControl(state),
    folderProblemCount: 0, syncingFolderCount: 0, busy: false, lifecycleRunning: () => false,
    runAction: name => started.push(name), send: name => started.push(name) };
  const header = read(`hosts/${host}/ui/Header.qml`);
  const shown = run(one(header, /visible: (root\.canControl|.*root\.service\.canControlService)\n/),
    { root: { service: own, canControl: own.canControlService } });
  const controller = read(`hosts/${host}/controllers/PanelController.qml`);
  const lift = name => one(controller, new RegExp(`^    function ${name}\\([^]*?^    }`, "m"));
  // Illogical's popup asks for the right to switch, the others' controller does.
  const key = host !== "illogical-impulse" ? "requestServiceToggle()" : "var controller = { requestServiceToggle };\n"
    + one(read(`hosts/${host}/ui/SyncshellPanelPopup.qml`), /if \(event\.key === Qt\.Key_P .+/);
  run(lift("requestServiceToggle") + key, { service: own, busy: false, acceptingResults: true, submitting: false, form: "", confirmation: null,
    submittedAction: "", view: {}, send: own.send, event: { key: 1 }, Qt: { Key_P: 1 }, host: { service: own } });
  return [(model.statusVariant ?? model.iconVariant)(own), shown, started.length];
};

test("no Syncthing: exclamation mark, no switch and a dead p in every shell", () => {
  assert.deepEqual(Object.keys(controls).sort(), Object.keys(shells).sort());
  for (const [host, look] of Object.entries(controls)) {
    for (const state of [missing, leftoverService]) assert.deepEqual(look(state), ["notify", false, 0], host);
    // It comes back with the program, without a restart of anything.
    assert.deepEqual(look(stoppedService), ["pause", true, 1], host);
  }
});

// A rule means "new section": one under the header, one above the footer.
const rules = {
  omarchy: { main: "PanelSeparator {", footer: "PanelSeparator {" },
  "dux-shell": { main: "implicitHeight: Theme.outlineWidth", footer: "implicitHeight: Theme.outlineWidth" },
  "illogical-impulse": { footer: "implicitHeight: 1\n" },
  caelestia: { main: "        SectionRule {" },
};

test("the panels rule off the header and the footer, and nothing inside More", () => {
  const count = (host, file, mark) => read(`hosts/${host}/ui/${file}.qml`).split(mark).length - 1;
  for (const [host, { main, footer }] of Object.entries(rules)) {
    if (main) assert.equal(count(host, "SyncshellPanelPopup", main), footer ? 1 : 2, host);
    if (footer) assert.equal(count(host, "FooterActions", footer), 1, host);
    // Omarchy's one rule in More parts several broken folders.
    if (host !== "omarchy")
      for (const mark of ["implicitHeight: 1\n", "implicitHeight: Theme.outlineWidth", "SectionRule"]) assert.equal(count(host, "BodyMore", mark), 0, host);
  }
});

test("the numbers in the header end at the right edge in every shell", () => {
  for (const host of ["omarchy", "dux-shell", "caelestia"])
    assert.match(read(`hosts/${host}/ui/SharedWidgetInfoPair.qml`), /horizontalAlignment: Text\.AlignRight/, host);
  assert.match(read("hosts/noctalia/ui/SharedWidgetInfoPair.luau"), /text = tostring\(value\).*textAlign = "end"/);
  // Illogical's forms use the same row for longer texts, on the left.
  const header = read("hosts/illogical-impulse/ui/Header.qml");
  for (const label of ["Folders", "Devices", "Tracked"])
    assert.match(header, new RegExp(`valueAlignment: Text\\.AlignRight\\s+label: "${label}"`), label);
});

test("without Syncthing the installation row shows a sign and a dash in every shell", () => {
  const rows = {
    omarchy: /installationStatusColor\(\)[^]*?text: root\.executablePath \|\| "—"/,
    "dux-shell": /name: "info"[^]*?Theme\.success : Theme\.warning[^]*?text: root\.installation\.executablePath \|\| "—"/,
    caelestia: /text: "info"[^]*?"success" : "warning"[^]*?text: root\.installation\.executablePath \|\| "—"/,
    "illogical-impulse": /name: "info"[^]*?"success" : "warning"[^]*?text: root\.installation\.executablePath \|\| "—"/,
    noctalia: /name = "info-circle"[^]*?roles\.success or Palette\.roles\.warning[^]*?installation\.executablePath or "—"/,
  };
  for (const [host, row] of Object.entries(rows))
    assert.match(read(`hosts/${host}/ui/BodyMore.${host === "noctalia" ? "luau" : "qml"}`), row, host);
  // Both of Illogical's families bring the sign.
  for (const family of ["ii", "waffle"]) {
    assert.match(read(`hosts/illogical-impulse/ui/${family}/NativeStyle.qml`), /Component symbol: NativeSymbol {}/);
    assert.match(read(`hosts/illogical-impulse/ui/${family}/NativeSymbol.qml`), /info/);
  }
});

test("the installation hint under More is quiet: the warning is at the top", () => {
  // A caption is muted by itself unless it is given a color.
  for (const host of ["dux-shell", "caelestia", "illogical-impulse"]) {
    const hint = read(`hosts/${host}/ui/BodyMore.qml`).split("SharedWidgetCaption {")
      .find(block => block.includes("package manager.")).split("}")[0];
    assert.doesNotMatch(hint, /color:|tone:|muted:/, host);
  }
  assert.match(read("hosts/noctalia/ui/BodyMore.luau"), /Caption\.hint\("Install Syncthing[^"]+"\)/);
  assert.match(read("hosts/omarchy/ui/BodyMore.qml"), /Installs through Omarchy[^]*?color: root\.dim/);
});

test("More has an arrow in every shell", () => {
  const arrows = {
    "dux-shell/ui/BodyMore.qml": /iconAfter: true[^]*?moreOpen \? "expand_less" : "expand_more"/,
    "caelestia/ui/BodyMore.qml": /id: moreToggle[^]*?view\.more \? "expand_less" : "expand_more"/,
    "illogical-impulse/ui/BodyMore.qml": /trailingSymbol: root\.controller\.more \? "chevron-up" : "chevron-down"/,
    "noctalia/ui/BodyMore.luau": /v\.more and "chevron-up" or "chevron-down"/,
  };
  for (const [file, arrow] of Object.entries(arrows)) assert.match(read(`hosts/${file}`), arrow, file);
});

test("the counts are set off from the message above, and the icon from the title", () => {
  assert.match(read("hosts/omarchy/ui/Header.qml"), /spacing: Style\.space\(12\)/);
  for (const [host, gap] of [["dux-shell", "Theme\\.spacingM"], ["caelestia", "Tokens\\.spacing\\.medium"]]) {
    const header = read(`hosts/${host}/ui/Header.qml`);
    assert.match(header, new RegExp(`topMargin: ${gap} - root\\.spacing\\s+label: "Folders"`), host);
    assert.match(header, new RegExp(`RowLayout {[^}]*?spacing: ${gap}\\s+(?:Item|SharedWidgetMonoIcon) {`), host);
  }
});

test("the line for an empty folder tab is quiet in every shell", () => {
  const quiet = {
    "omarchy/ui/BodyTabFolders.qml": /"Folder status is unavailable\."[^}]*?color: root\.dim/,
    // A caption is muted by itself.
    "dux-shell/ui/BodyTabFolders.qml": /SharedWidgetCaption {\s+visible: root\.empty\s+Layout\.fillWidth: true\s+text: root\.placeholder\s+}/,
    "caelestia/ui/SyncshellPanelPopup.qml": /SharedWidgetCaption {\s+visible: root\.noFolders\s+Layout\.fillWidth: true\s+text: root\.folderPlaceholder\s+}/,
    "illogical-impulse/ui/BodyTabFolders.qml": /muted: true\s+text: [^\n]*"Folder status is unavailable\."/,
    "noctalia/ui/BodyTabFolders.luau": /"Folder status is unavailable\.", color = "on_surface_variant"/,
  };
  for (const [file, pattern] of Object.entries(quiet)) assert.match(read(`hosts/${file}`), pattern, file);
});

test("r and p are dimmed only while Syncthing is not installed", () => {
  const colors = {
    omarchy: { dim: "off", warning: "on" }, "dux-shell": { onSurfaceVariant: "off", warning: "on" },
    caelestia: { m3onSurfaceVariant: "off" }, "illogical-impulse": {},
  };
  const keys = {
    noctalia(state) {
      const hint = read("hosts/noctalia/ui/FooterShortcutHint.luau"), values = { missing: noctaliaSwitch(state).missing, s: state,
        controller: { status: {} }, Model: { syncthingMissing: (status, of) => !of.installation.available } };
      const off = run(lua(one(hint, /local missing = (.+)/).replace("{}", "null")), values);
      const color = run(one(hint, /text\("\[" .. key .. "\]", (.+?)\)/).replace(" and ", " && ").replace(" or ", " || "),
        { off, Palette: { roles: { warning: "on" } } }) === "on" ? "on" : "off";
      return Object.fromEntries([...hint.matchAll(/shortcut\("(\w)", "[^"]+"(, missing)?\)/g)].map(([, key, dims]) => [key, dims ? color : "on"]));
    },
  };
  for (const [host, palette] of Object.entries(colors)) keys[host] = state => {
    const hint = read(`hosts/${host}/ui/FooterShortcutHint.qml`), root = {
      service: { online: state.connection.online, installation: state.installation }, controller: { ...palette, syncthing: omarchyService(state) } };
    const Model = vm.createContext({});
    if (host !== "omarchy") vm.runInContext(read(`hosts/${host}/models/PanelModel.js`).replace(/^\.pragma library\n/, ""), Model);
    root.syncthingMissing = run(one(hint, /property bool syncthingMissing: (.+)/), { root, Model, service: root.service });
    return Object.fromEntries(["r", "p", "s"].map(key => {
      const color = run(one(hint, /(?:color|tone): (root\.syncthingMissing.+)/), { root, shortcut: { modelData: [key] }, Theme: palette,
        Colours: { palette }, Model: { WARNING: "on" } });
      return [key, { muted: "off", warning: "on" }[color] ?? color];
    }));
  };
  assert.deepEqual(Object.keys(keys).sort(), Object.keys(shells).sort());
  const all = value => ({ r: value, p: value, s: "on" });
  const online = { ...starting, connection: { phase: "online", online: true } };
  for (const [host, look] of Object.entries(keys)) {
    for (const state of [missing, leftoverService]) assert.deepEqual(look(state), all("off"), host);
    // A remote Syncthing needs no program here.
    for (const state of [stoppedService, starting, online, { ...online, installation: { available: false } }])
      assert.deepEqual(look(state), all("on"), host);
  }
});

test("without folders More follows the one line, without the card's empty space", () => {
  // On Dux each tab is as high as its own content; Caelestia gives both the taller
  // one's height, and the line needs none of it.
  assert.match(read("hosts/dux-shell/ui/SyncshellPanelPopup.qml"),
    /StackLayout {[^}]*?preferredHeight: currentIndex === 0 \? foldersTab\.implicitHeight : devicesTab\.implicitHeight/);
  for (const tab of ["BodyTabFolders", "BodyTabDevices"])
    assert.doesNotMatch(read(`hosts/dux-shell/ui/${tab}.qml`), /Layout\.fillHeight: true/, tab);
  assert.match(read("hosts/caelestia/ui/SyncshellPanelPopup.qml"),
    /visible: !root\.noFolders \|\| [^\n]*pendingFolderOffers\(\)\.length > 0\s+Layout\.fillWidth: true\s+implicitHeight: folders \? folderPage\.implicitHeight : /);
  // Illogical unloads its cards, but a hidden Loader alone gives up its space.
  for (const tab of ["BodyTabFolders", "BodyTabDevices"])
    assert.match(read(`hosts/illogical-impulse/ui/${tab}.qml`), /active: root\.controller\.\w+ !== null\s+\/\/[^\n]*\s+visible: active\n/, tab);
});

test("a folder opens in the file manager, not in a list of programs", () => {
  const card = read("hosts/dux-shell/ui/BodyTabFoldersCard.qml");
  assert.match(card, /SessionService\.openPath\(path\)/);
  assert.match(card, /import qs\.Services/);
  assert.doesNotMatch(card, /"dms", "open"/);
});

test("a folder that syncthing keeps as ~/name opens in every shell", () => {
  for (const file of ["illogical-impulse/ui/BodyTabFoldersCard.qml", "dux-shell/ui/BodyTabFoldersCard.qml", "caelestia/ui/BodyTabFoldersCard.qml", "omarchy/controllers/PanelController.qml"])
    assert.match(read(`hosts/${file}`), /Paths\.resolveFolderPath\(folder( \? folder)?\.path/, file);
  assert.match(read("hosts/noctalia/controllers/PanelController.luau"), /function Controller:openPath\(path\)[^]*?expandPath/);
});

test("accepting a device is a request in the title, on the button and on the check mark", () => {
  const files = {
    omarchy: ["BodyTabDevicesAcceptForm.qml", "BodyTabDevices.qml"], "dux-shell": ["BodyTabDevicesAcceptForm.qml", "BodyTabDevices.qml"],
    caelestia: ["BodyTabDevicesAcceptForm.qml", "BodyPendingRequests.qml"],
    "illogical-impulse": ["BodyTabDevicesAddForm.qml", "BodyPendingRequests.qml"],
    noctalia: ["BodyTabDevicesAcceptForm.luau", "BodyPendingRequests.luau"],
  };
  for (const [host, [form, list]] of Object.entries(files)) {
    // Each host in its own capitals.
    const text = ["omarchy", "noctalia"].includes(host) ? "ACCEPT REMOTE DEVICE REQUEST" : "Accept remote device request";
    const source = read(`hosts/${host}/ui/${form}`);
    assert.equal(source.split(`"${text}"`).length - 1, 2, `${host}: title and button`);
    assert.ok(read(`hosts/${host}/ui/${list}`).includes('"Accept remote device request"'), `${host}: check mark`);
    assert.doesNotMatch(source + read(`hosts/${host}/ui/${list}`), /accept remote device connection/i, host);
  }
});

test("a request for a folder that is already here has an info sign with Omarchy's words", () => {
  const words = one(read("hosts/omarchy/models/PanelModel.js"), /helpText: existing \? "([^"]+)" \+ name \+ "\." : ""/);
  assert.equal(words, "This folder already exists here.\\nAccepting shares it with ");
  const lists = { caelestia: ["BodyPendingRequests", "BodyTabFoldersAddForm"], "dux-shell": ["BodyTabFolders", "BodyTabFoldersAddForm"] };
  for (const host of ["caelestia", "dux-shell", "illogical-impulse"]) {
    const model = vm.createContext({});
    vm.runInContext(read(`hosts/${host}/models/PanelModel.js`).replace(/^\.\w.*$/gm, ""), model);
    assert.equal(model.offerHelp({ existing: true }, "phone"), JSON.parse(`"${words}phone."`), host);
    assert.equal(model.offerHelp({ existing: false }, "phone"), "", host);
    for (const file of lists[host] ?? []) assert.match(read(`hosts/${host}/ui/${file}.qml`), /info: Model\.offerHelp\(offer, /, `${host} ${file}`);
    assert.doesNotMatch(read(`hosts/${host}/ui/BodyPendingRequests.qml`), /already here, by/, host);
  }
  assert.ok(read("hosts/noctalia/models/PanelModel.luau").includes(`"${words}" .. by .. "."`));
  // In the warning color, on the closed field and in the list.
  for (const [file, sign] of [["caelestia/ui/SharedWidgetDropdown.qml", /text: "info"\s+fill: 1\s+color: Model\.WARNING/g],
    ["dux-shell/ui/SharedWidgetDropdown.qml", /name: "info"\s+filled: true\s+size: 14\s+color: Theme\.warning/g],
    ["illogical-impulse/ui/SharedWidgetDropdown.qml", /property: "infoColor"; value: root\.style\.colorFor\("warning"\)/g],
    ["noctalia/ui/SharedWidgetDropdown.luau", /table\.insert\(cells, infoGlyph\(\)\)/g]])
    assert.equal(read(`hosts/${file}`).match(sign).length, file.startsWith("illogical") ? 1 : 2, file);
});

test("a hint names the tab that has the button it means", () => {
  for (const host of ["omarchy", "dux-shell", "caelestia", "illogical-impulse", "noctalia"])
    assert.ok(read(`hosts/${host}/ui/BodyTabFoldersShareForm.${host === "noctalia" ? "luau" : "qml"}`)
      .includes('"No remote devices available. Add one in the Devices tab."'), host);
  // Hidden while the form with the shared folders is open.
  for (const [file, hidden] of [["omarchy/ui/BodyTabDevices.qml", "!root.foldersOpen"],
    ["dux-shell/ui/BodyTabDevices.qml", 'form !== "device-folders"'],
    ["caelestia/ui/SyncshellPanelPopup.qml", 'view.form !== "device-folders"'],
    ["illogical-impulse/ui/BodyTabDevices.qml", 'view !== "device-folders"'],
    ["noctalia/ui/BodyTabDevices.luau", 'view.form.kind == "deviceFolders"']]) {
    const [before, after] = read(`hosts/${file}`).split('"No folders are shared. Share one in the Folders tab."');
    assert.ok(after !== undefined, file);
    assert.ok(before.slice(-450).includes(hidden), file);
  }
});

test("without a remote device the share form shows only the hint", () => {
  const form = read("hosts/illogical-impulse/ui/BodyTabFoldersShareForm.qml");
  // The label, the choice, the line below it and the button.
  assert.equal(form.match(/^        visible: root\.hasDevices$/gm).length, 4);
  assert.match(form, /visible: !root\.hasDevices\n        muted: false\n        tone: "warning"/);
  const [, none, some] = read("hosts/noctalia/ui/BodyTabFoldersShareForm.luau").match(/if #devices == 0 then([^]*?)\n    else([^]*?)\n    end/);
  assert.doesNotMatch(none, /MultiSelect|TextButton/);
  assert.match(some, /MultiSelect[^]*TextButton/);
});

// A missing import is only a line in the log: the field stays empty, and the
// tests that read the source for a text still find it.
test("every file imports the scripts it uses", () => {
  const all = readdirSync(new URL("..", import.meta.url), { recursive: true }).filter(file => /^(hosts|shared)\//.test(file));
  for (const [end, line, comment] of [[".qml", /^import ".*" as (\w+)/gm, /\/\/.*/g], [".luau", /^local (\w+) = require\(/gm, /--.*/g]]) {
    const files = all.filter(file => file.endsWith(end));
    const imports = file => [...read(file).matchAll(line)].map(hit => hit[1]);
    const names = [...new Set(files.flatMap(imports))];
    assert.ok(files.length > 30 && names.includes("Model"), `${files.length} ${end} files, ${names}`);
    const wrong = files.flatMap(file => {
      const code = read(file).replace(/"(?:\\.|[^"\\])*"/g, '""').replace(comment, "");
      return names.filter(name => !imports(file).includes(name) && new RegExp(`(?<![\\w.])${name}\\.\\w`).test(code)
        && !new RegExp(`\\blocal ${name}\\b`).test(code)).map(name => `${file} uses ${name}`);
    });
    assert.deepEqual(wrong, []);
  }
});

// In QML a property hides a signal of the same name, and calling it throws.
test("no QML object gives one name to a property, a signal and a function", () => {
  const files = readdirSync(new URL("..", import.meta.url), { recursive: true }).filter(file => /^(hosts|shared)\/.*\.qml$/.test(file));
  const wrong = [];
  for (const file of files) {
    const objects = [new Set()];
    const code = read(file).replace(/"(?:\\.|[^"\\])*"/g, '""').replace(/\/\/.*/g, "");
    for (const [part, name] of code.matchAll(/^\s*(?:default |required |readonly )*(?:property [\w.<>]+|signal|function) (\w+)|[{}]/gm)) {
      if (part === "{") objects.push(new Set());
      else if (part === "}") objects.pop();
      else if (objects.at(-1).has(name)) wrong.push(`${file}: ${name}`);
      else objects.at(-1).add(name);
    }
    assert.equal(objects.length, 1, file);
  }
  assert.deepEqual(wrong, []);
});

test("a script has every name that QML takes from it", () => {
  const files = readdirSync(new URL("..", import.meta.url), { recursive: true }).filter(file => /^(hosts|shared)\/.*\.qml$/.test(file));
  const wrong = [];
  let seen = 0;
  for (const file of files) {
    const code = read(file).replace(/\/\/.*/g, "");
    for (const [, path, alias] of code.matchAll(/^import "(.*\.js)" as (\w+)/gm)) {
      const script = read(new URL(path, new URL(file, "file:///")).pathname.slice(1));
      const names = new Set([...script.matchAll(/^(?:function|var|const|let) (\w+)/gm)].map(hit => hit[1]));
      for (const [, name] of code.replace(/"(?:\\.|[^"\\])*"/g, '""').matchAll(new RegExp(`(?<![\\w.])${alias}\\.(\\w+)`, "g"))) {
        seen++;
        if (!names.has(name)) wrong.push(`${file}: ${alias}.${name}`);
      }
    }
  }
  assert.ok(seen > 300, `only ${seen} uses`);
  assert.deepEqual(wrong, []);
});

test("the link to More looks like the error beside it, and a second click closes More", () => {
  const link = (host, ends) => one(read(`hosts/${host}/ui/BodyTabFoldersCard.qml`), new RegExp(`(${ends[0]}[^]*?\\(see "More" below\\)'[^]*?${ends[1]})`));
  const omarchy = link("omarchy", ["id: errorHint", "onClicked"]);
  assert.match(omarchy, /foreground: root\.urgent[^]*fontSize: Style\.font\.caption\s+horizontalPadding: 0/);
  const dux = link("dux-shell", ["visible: root\\.errors", "onClicked.*\\n"]);
  assert.match(dux, /fontSize: Theme\.fontSizeSmall\s+textColor: Theme\.error\s+horizontalPadding: 0/);
  assert.match(dux, /moreOpen = !root\.controller\.moreOpen/);
  const illogical = link("illogical-impulse", ["objectName: \"folder-errors\"", "showDiagnostics"]);
  assert.match(illogical, /compactPadding: 0\s+size: "caption"\s+tone: "danger"/);
  assert.match(illogical, /if \(root\.controller\.more\)\s+root\.controller\.more = false;/);
  const caelestia = link("caelestia", ["id: seeMore", "onClicked.*\\n"]);
  assert.match(caelestia, /root\.moreToggled\(\)/);
  assert.match(read("hosts/caelestia/ui/SyncshellPanelPopup.qml"), /onMoreToggled: more\.toggle\(\)/);
  assert.match(caelestia, /statusColour\(Colours\.palette, "error"\)\s+font: Tokens\.font\.label\.medium/);
  assert.match(read("hosts/noctalia/ui/BodyTabFoldersCard.luau"), /v\.more = folder\.id, not v\.more[^]*Caption\.hint\('\(see "More" below\)', "error"\)/);
});

test("the copy sign in a card is set like the sign before the name", () => {
  assert.match(read("hosts/caelestia/ui/SharedWidgetCard.qml"), /id: copyButton[^}]*font: nameButton\.font/);
  for (const family of ["ii", "waffle"]) {
    const [, before] = read(`hosts/illogical-impulse/ui/${family}/NativeButton.qml`).match(/property int leadingSize: (\d+)/);
    assert.match(read("hosts/illogical-impulse/ui/SharedWidgetIdCopyButton.qml"), new RegExp(`symbolSize: ${before}\\b`));
  }
});

test("omarchy's cards stand a moment without their folder or device", () => {
  assert.match(read("hosts/omarchy/ui/BodyTabFolders.qml"), /folder: modelData \|\| \(\{\}\)/);
  assert.match(read("hosts/omarchy/ui/BodyTabDevices.qml"), /device: root\.selectedDevice \|\| \(\{\}\)/);
});

test("every shell has the same title and one copy button of glyph and \"ID\"", () => {
  for (const host of Object.keys(shells)) {
    const lua = host === "noctalia" ? "luau" : "qml", header = read(`hosts/${host}/ui/Header.${lua}`);
    assert.match(header, /"Syncshell"/, host);
    assert.match(header, /"\(BACKEND: SYNCTHING\)"/, host);
    assert.match(read(`hosts/${host}/ui/SharedWidgetIdCopyButton.${lua}`), /text(:| =) "ID"/, host);
    // Its places set the size, never other words or another shape.
    for (const place of ["Header", "SharedWidgetCard"]) if (host !== "noctalia" || place === "Header") {
      const source = read(`hosts/${host}/ui/${place}.${lua}`), use = source.slice(source.search(/IdCopyButton( \{|\.render)/)).split(/\n\s*}/)[0];
      assert.doesNotMatch(use, /\b(caption|text|variant|iconOnly|flat):/, `${host} ${place}`);
    }
  }
});

test("omarchy's requests cannot be answered while syncthing is stopped", () => {
  for (const tab of ["Folders", "Devices"])
    assert.match(read(`hosts/omarchy/ui/BodyTab${tab}.qml`), /actionsEnabled: .*root\.syncthing\.online && /, tab);
});

test("the arrow keys reach the header's ID, but start below it", () => {
  const popup = read("hosts/omarchy/ui/SyncshellPanelPopup.qml");
  assert.match(read("hosts/omarchy/ui/Header.qml"), /keyboardRows: \[\[copyDeviceIdButton\]\]/);
  assert.match(popup, /var rows = header\.keyboardRows\.concat\(\[\[sectionTabs\]\]\)/);
  assert.equal(popup.match(/PanelNavigation\.first\(/g).length, 1, "one start, below the header");
  assert.match(popup, /PanelNavigation\.first\(controlRows\.slice\(header\.keyboardRows\.length\)/);
  assert.match(read("hosts/noctalia/models/PanelNavigation.luau"), /start = actions\[1\]\.node\.props\.key == "Copy ID" and actions\[2\]/);
});

test("device and share forms open on their first field in every shell", () => {
  for (const [form, field] of [["BodyTabDevicesAddForm", /idField\.field|deviceIdField/], ["BodyTabDevicesAcceptForm", /nameField/],
    ["BodyTabFoldersShareForm", /devicePicker/], ["BodyTabDevicesFoldersForm", /folderPicker/]]) {
    for (const host of ["omarchy", "dux-shell"]) {
      const [, body] = read(`hosts/${host}/ui/${form}.qml`).match(/function focusFirst\(\) \{([^}]*)\}/) ?? [];
      assert.match(body ?? "", field, `${host} ${form}`);
    }
    assert.match(read(`hosts/caelestia/ui/${form}.qml`), /syncshellInitialFocus|initialFocus: true/, `caelestia ${form}`);
  }
  const omarchy = read("hosts/omarchy/ui/BodyTabDevices.qml") + read("hosts/omarchy/ui/BodyTabFolders.qml");
  for (const form of ["foldersForm", "addForm", "acceptForm", "folderSharingForm"]) assert.match(omarchy, new RegExp(`onOpened: \\{[^}]*${form}\\.focusFirst\\(\\)`), form);
  assert.match(read("hosts/noctalia/ui/BodyTabDevicesAddForm.luau"), /"Device ID", \{ focus = true/);
  assert.match(read("hosts/noctalia/ui/BodyTabDevicesAcceptForm.luau"), /"Optional name", focus = true/);
  assert.match(read("hosts/noctalia/controllers/PanelController.luau"), /actionCursor = "key:shares-sharing"/);
});

test("omarchy's lists, filters and forms stay on the screen above a bar at the bottom", () => {
  for (const file of ["BodyFormSideCard", "BodyTabFoldersViewOptions", "SharedWidgetDropdown", "SharedWidgetMultiSelect"]) {
    const source = read(`hosts/omarchy/ui/${file}.qml`);
    assert.match(source, /^import Quickshell$/m, file);
    assert.match(source, /margins: Style\.space\(\d+\)\s+bottomMargin: Math\.max\(Style\.space\(\d+\), \w+\.QsWindow\.window\?\.barBelow \|\| 0\)/, file);
  }
});

test("a filter window without room below its button stands beside it", () => {
  assert.match(read("hosts/caelestia/ui/SharedWidgetDropdown.qml"), /x: parent\.width - width - \(y < below \? filterButton\.width \+ searchRow\.spacing : 0\)/);
  assert.match(read("hosts/illogical-impulse/ui/SharedWidgetDropdown.qml"), /rightMargin = filters\.y < below \? accessory\.width \+ searchRow\.spacing : 0/);
});

test("only the core decides whether a folder has a problem, and syncing comes first", () => {
  for (const file of ["omarchy/models/PanelModel.js", "dux-shell/models/PanelModel.js", "caelestia/models/PanelModel.js", "illogical-impulse/models/PanelModel.js", "noctalia/models/PanelModel.luau"]) {
    const source = read(`hosts/${file}`);
    assert.doesNotMatch(source, /pullErrors( or 0\))? > 0/, file);
    assert.match(source, /[!~]==? "syncing"\)?( then)? return "ERROR"|!== "syncing"\)\s+return "ERROR"/, file);
  }
});
