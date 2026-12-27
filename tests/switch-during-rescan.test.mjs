// The switch and `p` do the same in every shell, also while folders are
// scanned: both stop Syncthing, and a scan cut short by that is no failure.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import vm from "node:vm";

const read = path => readFileSync(new URL(`../hosts/${path}`, import.meta.url), "utf8");
const lift = (source, name) => source.match(new RegExp(`^    function ${name}\\([^]*?^    }`, "m"))[0];

test("the switch and p go through one function that a scan does not block", () => {
  for (const host of ["caelestia", "dux-shell", "illogical-impulse"]) {
    const header = read(`${host}/ui/Header.qml`), popup = read(`${host}/ui/SyncshellPanelPopup.qml`);
    assert.match(header, /onToggled[^]{0,40}requestServiceToggle\(/, host);
    assert.match(popup, /controller\.requestServiceToggle\(/, host);
    assert.match(header, /service\.serviceToggling/, host);
    const calls = [], service = { canControlService: true, busy: true, refreshing: false, lifecycle: { active: true }, _actionName: "folder.rescan-all",
      lifecycleRunning: () => false, queueServiceToggle: () => calls.push("queued") > 0, runAction: name => calls.push(name) > 0 };
    const context = vm.createContext({ service, busy: true, blocked: true, pending: false, acceptingResults: true, submitting: false, submittedAction: "folder.rescan-all",
      form: "", confirmation: null, view: {}, send: name => calls.push(name) > 0 });
    vm.runInContext(lift(read(`${host}/controllers/PanelController.qml`), "requestServiceToggle"), context);
    context.requestServiceToggle();
    Object.assign(service, { busy: false, refreshing: true });
    context.requestServiceToggle();
    Object.assign(service, { refreshing: false, _actionName: "" });
    Object.assign(context, { busy: false, blocked: false, submittedAction: "" });
    context.requestServiceToggle();
    assert.deepEqual(calls, ["queued", "queued", "lifecycle.stop"], host);
  }
  assert.match(read("omarchy/ui/Header.qml"), /serviceBusy: root\.syncthing \? root\.syncthing\.serviceActionRunning : false/);
  const noctalia = read("noctalia/ui/Header.luau");
  assert.match(noctalia, /onChange = function\(\) controller:toggleService\(\) end/);
  assert.doesNotMatch(noctalia, /toggleRevision/);
});

test("no shell keeps a notice about the stop for the next start", () => {
  const shared = readFileSync(new URL("../shared/AdapterService.qml", import.meta.url), "utf8");
  for (const source of [shared, ...["caelestia", "dux-shell", "illogical-impulse"].map(host => read(`${host}/controllers/PanelController.qml`))])
    assert.doesNotMatch(source, /Syncthing stopped/);
});

test("Omarchy: a stop ends the scan without an error", () => {
  const source = read("omarchy/OmarchyService.qml");
  const start = (tracked = true) => {
    const answers = [], errors = [], notices = [], context = vm.createContext({ online: true, canControlService: true, serviceActive: true, serviceActionRunning: false,
      stopRequested: false, controlError: "", folderMutationError: "", folderMutationBusy: false, folderMutationAction: "", folderMutationId: "", folderMutationNotice: "",
      noticeTimer: { stop() {} }, setFolderError: text => text && errors.push(text), notify() {}, actionError: (error, fallback) => error?.message || fallback,
      publishFolderNotice: text => notices.push(text), scanningFolderIds: () => ["docs"], folderLabel: id => id,
      rescanTracker: { runningFolderIds: [], reset() { this.runningFolderIds = []; },
        acceptResult(data) { if (data.state === "completed") context.completeRescan(); else this.runningFolderIds = ["docs"]; return true; } },
      core: { action: (name, args, done) => answers.push([name, done]) } });
    context.root = context;
    for (const name of ["isRescanAction", "clearFolderAction", "completeRescan", "finishFolderAction", "failFolderAction", "runFolderAction", "runLifecycle", "toggleService"])
      vm.runInContext(lift(source, name), context);
    const offline = source.match(/^    onOnlineChanged: ({[^]*?^    })/m)[1];
    const goOffline = () => { context.online = false; vm.runInContext(offline, context); };
    context.runFolderAction("folder.rescan-all", "rescan-all", "", {}, "done");
    if (tracked) answers[0][1](true, { state: "running" });
    return { context, answers, errors, notices, goOffline };
  };
  // The scan is known to run: its folder action ends with the stop.
  let now = start();
  now.context.toggleService();
  now.goOffline();
  assert.deepEqual([now.answers[1][0], now.errors, now.context.folderMutationBusy], ["lifecycle.stop", [], false]);
  // The core has not answered yet: whatever comes, it is no failure.
  for (const answer of [[true, { state: "running" }], [false, null, { message: "connection refused" }]]) {
    now = start(false);
    now.context.toggleService();
    now.answers[0][1](...answer);
    now.goOffline();
    assert.deepEqual([now.errors, now.context.folderMutationBusy], [[], false]);
  }
  // A scan that was done in time still says so.
  now = start(false);
  now.context.toggleService();
  now.answers[0][1](true, { state: "completed" });
  assert.deepEqual([now.notices, now.errors], [["Rescan complete for all folders"], []]);
  // Syncthing going away by itself is still worth an error, also later.
  now = start();
  now.goOffline();
  assert.equal(now.errors.length, 1);
  now = start();
  now.context.toggleService();
  now.answers[1][1](true, {});
  assert.equal(now.context.stopRequested, false);
});

test("Noctalia: a stop ends the scan without an error", () => {
  const service = read("noctalia/NoctaliaService.luau"), controller = read("noctalia/controllers/PanelController.luau");
  assert.match(service, /if intent\.request\.action == "lifecycle\.stop" then status\.rescan = nil end/);
  assert.match(controller.match(/^function Controller:toggleService\(\)[^]*?^end/m)[0], /if pending or self\.status\.busy then\s+self\.view\.nextAction = action/);
});

test("folder and device requests wait until Syncthing runs again", () => {
  const caelestia = read("caelestia/ui/BodyPendingRequests.qml");
  assert.deepEqual(caelestia.match(/disabled: .+/g), Array(2).fill("disabled: !root.selected || root.controller.busy || !root.controller.fresh"));
  assert.equal(read("illogical-impulse/ui/BodyPendingRequests.qml").match(/enabled: .+root\.service\.online/g).length, 2);
});

test("r does nothing where the button is off, instead of showing an error", () => {
  const shared = readFileSync(new URL("../shared/AdapterService.qml", import.meta.url), "utf8");
  const press = state => {
    const sent = [], context = vm.createContext({ online: true, busy: false, refreshing: false, folders: [{ paused: true }, { paused: false }],
      _shownTimer: { restart() {} }, runAction: name => sent.push(name) > 0, ...state });
    vm.runInContext(lift(shared, "rescanAllFolders"), context);
    context.rescanAllFolders();
    return sent.length;
  };
  assert.deepEqual([{}, { online: false }, { busy: true }, { refreshing: true }, { folders: [{ paused: true }] }, { folders: [] }].map(press), [1, 0, 0, 0, 0, 0]);
});
