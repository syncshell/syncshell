import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import vm from "node:vm";
const model = vm.createContext({});
vm.runInContext(readFileSync(new URL("../hosts/caelestia/models/PanelModel.js", import.meta.url), "utf8").replace(/^\.pragma library\n/, ""), model);
// Common parity cases from the DMS behavior fixtures; no host UI is imported.
const folders = [
  { id: "z", label: "Documents", path: "/work/docs", status: { state: "idle" } },
  { id: "a", label: "Documents", path: "/home/docs", status: { state: "idle" } },
  { id: "busy", label: "Uploads", status: { state: "syncing" } },
  { id: "error", label: "Broken", status: { state: "idle", pullErrors: 1, problem: true } },
  { id: "paused", label: "Archive", paused: true, status: { state: "idle" } },
  { id: "unknown", label: "Starting", status: {} },
];
const ids = rows => Array.from(rows, row => row.value);
test("fuzzy search matches the current Omarchy behavior", () => {
  const source = readFileSync(new URL("../hosts/omarchy/ui/SharedWidgetDropdown.qml", import.meta.url), "utf8");
  const reference = vm.createContext({});
  vm.runInContext(source.match(/^    function matchesSearch\([^]*?^    }/m)[0], reference);
  for (const label of ["Documents", "Archive 2026", "Shared Photos", "", "aabb"])
    for (const query of ["dcm", "  DOC  ", "ar26", "s p", "", "bbb", "nope"])
      assert.equal(model.matchesSearch(label, query), reference.matchesSearch(label, query));
});
test("duplicate labels, mixed filters, path search and priority sorting preserve IDs", () => {
  assert.deepEqual(ids(model.options(folders, "dcm", null, "name", true)), ["a", "z"]);
  assert.deepEqual(ids(model.options(folders, "", ["active", "errors"], "active", true)), ["busy", "error"]);
  assert.deepEqual(ids(model.options(folders, "/work", null, "name", true)), ["z"]);
  assert.equal(model.options(folders, "", [], "name", true).length, 0);
  assert.equal(model.selectedId(folders.slice().reverse(), "a"), "a");
});
test("stale state never reports current folder or device status", () => {
  assert.ok(folders.every(f => model.folderGroup(f, false) === "unknown"));
  assert.equal(model.deviceStatus({ connected: true }, false), "UNKNOWN");
  assert.equal(model.selectedId([], "gone"), "");
  assert.equal(model.selectedId(folders, ""), folders[0].id);
  // None: the next click must not hit another folder.
  assert.equal(model.selectedId(folders, "gone"), "gone");
});
test("searching a multiselect does not remove hidden selections", () => {
  assert.deepEqual(Array.from(model.toggle(["a", "hidden"], "a")), ["hidden"]);
});
test("every selector searches stable IDs even when labels and details omit them", () => {
  const rows = [
    { value: "folder-a", label: "Documents", detail: "valid" },
    { value: "folder-b", label: "Documents", detail: "valid" },
    { value: "REMOTE-ID", label: "Laptop", detail: "tcp://192.0.2.1" },
  ];
  const matching = query => rows.filter(row => model.matchesOption(row, query)).map(row => row.value);
  assert.deepEqual(matching("folder-b"), ["folder-b"]);
  assert.deepEqual(matching("remote-id"), ["REMOTE-ID"]);
  assert.deepEqual(matching("192.0.2.1"), ["REMOTE-ID"]);
  assert.deepEqual(matching("dcm"), ["folder-a", "folder-b"]);
  assert.deepEqual(matching("missing"), []);
  assert.deepEqual(matching(""), rows.map(row => row.value));
});
test("one page at a time keeps its center at the anchor and inside the screen", () => {
  for (const center of [30, 350, 830]) {
    const page = model.geometry(400, 400, 1100, 900, center, 12);
    assert.equal(page.height, 400);
    assert.ok(page.center - page.height / 2 >= 0 && page.center + page.height / 2 <= 876);
  }
  assert.equal(model.geometry(400, 400, 1100, 900, 350, 12).center, 350);
});
test("More grows naturally and overflow clamps", () => {
  const geometry = h => model.geometry(400, h, 1100, 900, 400, 12);
  assert.equal(geometry(300).height, 300);
  assert.equal(geometry(500).height, 500);
  assert.equal(geometry(1500).height, 876);
});

test("count-only and state-only errors stay visible with fallback details", () => {
  for (const status of [{ state: "error", problem: true }, { state: "idle", pullErrors: 4, problem: true },
    { state: "idle", problem: true, errors: [{ path: "file", error: "denied" }] }]) {
    const folder = { id: "broken", status };
    assert.equal(model.hasErrors(folder), true);
    assert.ok(model.errorDetails(folder).length > 0);
  }
  assert.match(model.errorDetails({ status: { pullErrors: 4, problem: true } }), /no error details.*Showing 0 of 4 current errors/s);
  assert.match(model.errorDetails({ status: { problem: true, errors: [{ path: "file", error: "denied" }] } }), /denied\nfile/);
  assert.equal(model.errorDetails({ status: { state: "idle" } }), "");
  assert.equal(model.hasErrors(null), false);
});

test("folder presentation preserves state precedence, local-only and remaining bytes", () => {
  const folder = (status, extra = {}) => ({ id: "one", path: "/work/docs", label: "Archive", status, ...extra });
  const cases = [
    [folder({ state: "idle" }), false, "", false, false, "UNKNOWN"],
    [folder({ state: "error", problem: true }, { paused: true }), true, "", false, false, "UNLINKED"],
    [folder({ state: "idle", pullErrors: 1, problem: true }), true, "", false, false, "ERROR"],
    [folder({ state: "scanning" }), true, "", false, false, "SCANNING"],
    [folder({ state: "scanning", needTotalItems: 2 }), true, "", false, false, "SCAN+SYNC"],
    [folder({ state: "idle" }), true, "", true, true, "SCAN+SYNC"],
    [folder({ state: "syncing" }), true, "", false, false, "SYNCING"],
    [folder({ state: "idle" }), true, "one", false, false, "LINKED"],
    [folder({ state: "idle" }), true, "", false, false, "SYNCED"],
    // An idle folder that needs items is not syncing: the core says why.
    [folder({ state: "idle", needTotalItems: 1, outOfSync: "override" }), true, "", false, false, "OUT OF SYNC"],
    [folder({ state: "idle", outOfSync: "revert" }), true, "", false, false, "OUT OF SYNC"],
    [folder({ state: "idle", needTotalItems: 2, outOfSync: "waiting" }), true, "", false, false, "WAITING"],
    // Syncthing lists a file that no device can send among its errors.
    [folder({ state: "idle", needTotalItems: 1, outOfSync: "waiting", pullErrors: 1, problem: false }), true, "", false, false, "WAITING"],
    [folder({ state: "syncing", needTotalItems: 2, pullErrors: 1, problem: true }), true, "", false, false, "SYNCING"],
    [folder({ state: "idle", needTotalItems: 1, outOfSync: "override" }), true, "", true, false, "SYNCING"],
    [folder({}), true, "", false, false, "UNKNOWN"],
  ];
  for (const [f, fresh, linked, activity, scanning, expected] of cases) {
    assert.equal(model.folderStatus(f, fresh, linked, activity, scanning), expected);
    assert.ok(model.stateHelp(expected).startsWith(expected + " · "));
  }
  assert.match(model.folderMeta(folder({ state: "syncing", needTotalItems: 2, needBytes: 2048 }), true, "local", false), /2 items remaining.*2.*KiB.*Archive/);
  assert.match(model.folderMeta(folder({ state: "idle", globalFiles: 3 }, { devices: [{ id: "local" }] }), true, "local", false), /3 files.*local only/);
  assert.match(model.folderMeta(folder({ state: "idle" }), false, "local", false), /^Last reported:/);
  assert.equal(model.folderMeta(folder({ state: "idle", needTotalItems: 1, outOfSync: "override" }), true, "local", false),
    "Remote changes · override in Web UI · Archive");
  assert.equal(model.folderMeta(folder({ state: "idle", outOfSync: "revert" }), true, "local", false),
    "Local changes · revert in Web UI · Archive");
  assert.equal(model.folderMeta(folder({ state: "idle", needTotalItems: 2, outOfSync: "waiting" }), true, "local", false),
    "2 items remaining · no device has them · Archive");
  assert.equal(model.folderGroup(folder({ state: "idle", needTotalItems: 1, outOfSync: "override" }), true), "errors");
  assert.equal(model.folderGroup(folder({ state: "idle", needTotalItems: 1, outOfSync: "waiting" }), true), "active");
  // Omarchy: the configured label joins only transient states; counts are compact.
  const steady = { id: "x", label: "Sync Test", path: "/home/a/Sync-Test", devices: [{ id: "remote" }],
    status: { state: "idle", globalFiles: 153400, globalBytes: 138 } };
  assert.equal(model.folderMeta(steady, true, "local", false), "153k files · 138 B");
  assert.equal(model.folderMeta(steady, true, "local", true), "Scanning local changes · Sync Test");
});
test("activity is current and belongs to the displayed folder", () => {
  const activity = { folderId: "one", action: "Uploading", detail: "photo.jpg" };
  assert.equal(model.folderActivity({ id: "one" }, true, activity), "Uploading photo.jpg");
  assert.equal(model.folderActivity({ id: "two" }, true, activity), "");
  assert.equal(model.folderActivity({ id: "one" }, false, activity), "");
  assert.equal(model.folderActivity(null, true, activity), "");
});
test("remote share confirmation requires fresh connected unpaused device state", () => {
  for (const remoteState of ["valid", "paused", "unknown", "notSharing"]) {
    const folder = { devices: [{ id: "peer", remoteState }] };
    assert.equal(model.remoteShare(folder, { id: "peer", connected: true }, true), remoteState);
    assert.equal(model.remoteShare(folder, { id: "peer", connected: false }, true), "unknown");
    assert.equal(model.remoteShare(folder, { id: "peer", connected: true, paused: true }, true), "unknown");
    assert.equal(model.remoteShare(folder, { id: "peer", connected: true }, false), "unknown");
  }
});

test("error details group paths by reason and disclose bounded counts", () => {
  const folder = { status: { problem: true, pullErrors: 7, errors: [
    { path: "one", error: "denied" }, { path: "two", error: "denied" },
    { path: "three", error: "missing" } ] } };
  const detail = model.errorDetails(folder);
  assert.match(detail, /denied\none\ntwo/);
  assert.match(detail, /missing\nthree/);
  assert.equal(detail.match(/denied/g).length, 1);
  assert.match(detail, /Showing 3 of 7 current errors.*Open Web UI/s);
  assert.equal(model.hasErrors({ status: { state: "error", problem: true } }), true);
  assert.equal(model.hasErrors({ status: { problem: true, errors: [{ error: "missing" }] } }), true);
  assert.match(model.errorDetails({ status: { pullErrors: 4, problem: true } }), /no error details.*Showing 0 of 4/s);
  assert.equal(model.errorDetails({ status: { state: "idle" } }), "");
});

test("share descriptions preserve remote acceptance and pause explanations", () => {
  for (const [state, expected] of Object.entries({
    valid: "Remote share confirmed", paused: "Remote folder paused",
    notSharing: "Remote is not sharing back", unknown: "Remote acceptance unconfirmed",
  })) {
    const folder = { devices: [{ id: "peer", remoteState: state }] };
    assert.equal(model.remoteShareDescription(model.remoteShare(folder,
      { id: "peer", connected: true }, true)), expected);
    assert.equal(model.remoteShareDescription(model.remoteShare(folder,
      { id: "peer", connected: true }, false)), "Remote acceptance unconfirmed");
  }
});
test("hover cannot open the overview: Bar.checkPopout opens popouts whose entry equals a bar entry name", () => {
  const manifest = JSON.parse(readFileSync(new URL("../integrations/caelestia/manifest.json", import.meta.url), "utf8"));
  const bars = manifest.entryPoints.filter(e => e.type === "bar-entry").map(e => e.properties.name);
  const popouts = manifest.entryPoints.filter(e => e.type === "bar-popout").map(e => e.properties.entry);
  assert.deepEqual(popouts, [model.overviewPopout]);
  assert.ok(popouts.every(entry => !bars.includes(entry)));
});
test("status icon and tooltip follow Omarchy precedence without inventing success", () => {
  const base = { phase: "ready", online: true, canControlService: false, lifecycle: {}, installation: { available: true },
    folderProblemCount: 0, syncingFolderCount: 0, busy: false, currentActivity: {}, summaryText: "Up to date" };
  const s = over => Object.assign({}, base, over);
  assert.equal(model.statusVariant(null), "notify");
  assert.equal(model.statusVariant(s({ phase: "core-unavailable", online: false })), "notify");
  assert.equal(model.statusVariant(s({ canControlService: true, lifecycle: { active: false }, online: false })), "pause");
  assert.equal(model.statusVariant(s({ online: false, phase: "discovering" })), "sync");
  assert.equal(model.statusVariant(s({ online: false, phase: "error" })), "notify");
  assert.equal(model.statusVariant(s({ folderProblemCount: 1, syncingFolderCount: 1 })), "notify");
  assert.equal(model.statusVariant(s({})), "default");
  assert.equal(model.barTooltip(null), "Syncthing unavailable");
  assert.equal(model.barTooltip(s({})), "Syncthing: Up to date");
  assert.equal(model.barTooltip(s({ syncingFolderCount: 2 })), "Syncthing: Sync in progress...");
  // A folder that waits for the user shows the mark, not the sync arrows.
  assert.equal(model.statusVariant(s({ outOfSyncFolderCount: 1, syncingFolderCount: 1 })), "notify");
  assert.equal(model.barTooltip(s({ outOfSyncFolderCount: 1, syncingFolderCount: 1, summaryText: "1 folder out of sync" })),
    "Syncthing: 1 folder out of sync");
  assert.equal(model.barTooltip(s({ online: false, syncingFolderCount: 2, summaryText: "Syncthing unavailable" })), "Syncthing: Syncthing unavailable");
  assert.equal(model.barTooltip(s({ installation: { available: false } })), "Syncthing: Syncthing is not installed");
  assert.equal(model.barTooltip(s({ canControlService: true, lifecycle: { active: false } })), "Syncthing: Syncing stopped");
});
test("counts are formatted and pluralized like Omarchy", () => {
  const omarchy = vm.createContext({});
  // Only formatCount is compared; drop the QML JS directives.
  vm.runInContext(readFileSync(new URL("../hosts/omarchy/models/PanelModel.js", import.meta.url), "utf8").replace(/^\.(pragma|import) .*$/gm, ""), omarchy);
  for (const n of [0, 1, 999, 1000, 1500, 9999, 10000, 153000, 1250000])
    assert.equal(model.formatCount(n), omarchy.formatCount(n));
  assert.equal(model.plural(1, "shared folder"), "1 shared folder");
  assert.equal(model.plural(2, "shared folder"), "2 shared folders");
  assert.equal(model.statusIconUrl("/opt/p q", "sync", true), "file:///opt/p%20q/assets/mono/status-sync.svg");
});
test("status colours keep Omarchy's meanings with fixed signal hues", () => {
  const palette = { m3onSurfaceVariant: "M" };
  const S = model.SUCCESS, W = model.WARNING, E = model.ERROR;
  const colour = state => model.statusColour(palette, model.folderStateRole(state));
  assert.deepEqual(["SYNCED", "LINKED", "SYNCING", "SCANNING", "SCAN+SYNC", "UNLINKED", "ERROR", "UNKNOWN"].map(colour),
    [S, S, W, W, W, W, E, "M"]);
  assert.deepEqual(["CONNECTED", "PAUSED", "DISCONNECTED", "UNKNOWN"].map(s => model.statusColour(palette, model.deviceStateRole(s))),
    [S, W, "M", "M"]);
  assert.deepEqual(["removing", "upload", "sync"].map(a => model.statusColour(palette, model.activityRole(a))), [E, S, model.INFO]);
});


test("stopped service stays quiet without hiding real failures", () => {
  const stopped = { core: { protocolReady: true }, canControlService: true,
    lifecycle: { active: false }, online: false, lastError: "HTTP 502", actionError: "" };
  assert.equal(model.serviceStopped(stopped), true);
  assert.equal(model.serviceError(stopped), "");
  assert.equal(model.connectionMessage(stopped), "Syncing stopped");
  for (const service of [
    { ...stopped, lifecycle: { active: true } },
    { ...stopped, canControlService: false },
    { ...stopped, core: { protocolReady: false } },
  ]) {
    assert.equal(model.serviceStopped(service), false);
    assert.equal(model.serviceError(service), "HTTP 502");
  }
  assert.equal(model.serviceError({ ...stopped, actionError: "permission denied" }), "permission denied");
  assert.equal(model.connectionMessage({ ...stopped, online: true }), "");
});

test("drift offers both sides and prefers the running state", () => {
  let decision = model.driftDecision("enabled", { unitFileState: "disabled", activeState: "active" });
  assert.equal(decision.first.label, "Enable systemd autostart (preferred)");
  assert.equal(decision.second.label, "Set Syncthing config to disabled");
  decision = model.driftDecision("enabled", { unitFileState: "disabled", activeState: "inactive" });
  assert.equal(decision.first.label, "Set Syncthing config to disabled (preferred)");
  assert.equal(decision.second.label, "Enable systemd autostart");
  assert.equal(model.driftDecision("enabled", { unitFileState: "enabled", activeState: "active" }), null);
  assert.equal(model.driftDecision("enabled", { unitFileState: "masked", activeState: "active" }), null);
});

test("an empty label comes from the directory name", () => {
  assert.equal(model.pathLabel("/home/test/docs/"), "docs");
  assert.equal(model.pathLabel("/"), "/");
});

test("search needs a substring of a path, not scattered letters", () => {
  const option = { label: "paused-folder", value: "paused-one", detail: "/home/test/.cache/fx/a/paused-folder" };
  assert.equal(model.matchesOption(option, "alpha"), false);
  assert.equal(model.matchesOption(option, "pdfr"), true);
  assert.equal(model.matchesOption(option, ".cache/fx"), true);
});

test("an offer for a folder that is already here asks to share it", () => {
  const source = readFileSync(new URL("../hosts/caelestia/controllers/PanelController.qml", import.meta.url), "utf8");
  const method = name => source.match(new RegExp("^    function " + name + "\\([^]*?^    }", "m"))[0];
  let shared;
  let saved;
  const offer = { folderId: "libraries", deviceId: "OPTI", label: "libraries", existing: true };
  const service = { actionError: "", busy: false,
    pendingFolderOffers: () => [offer], folder: id => id === "libraries" ? { id, label: "Libraries" } : null,
    folderLabel: () => "Libraries", deviceName: () => "workstation", device: () => null,
    setFolderSharing(...args) { saved = args; return true; },
    shareFolderWithOffer(...args) { shared = args; return true; } };
  const panel = vm.createContext({ Model: { clone: value => JSON.parse(JSON.stringify(value)), question: model.question, label: model.label }, service,
    view: { form: "", confirmation: null, draft: {} }, error: "", busy: false, fresh: true,
    acceptingResults: true, submittedAction: "", submitted: null,
    restoreFocus() {}, reconcile() {}, suggestFolderId() {} });
  panel.update = values => { panel.view = Object.assign({}, panel.view, values); };
  for (const name of ["openForm", "confirmOfferShare", "chooseFolderOffer", "requestConfirmation", "cancelConfirmation",
    "validTarget", "send", "dispatch", "acceptConfirmation"])
    vm.runInContext(method(name), panel);
  // The checkmark asks instead of opening the Add form.
  panel.openForm("add-folder", offer);
  assert.equal(panel.view.form, "");
  const asked = panel.view.confirmation;
  assert.equal(asked.title, "Share the folder <b>Libraries</b> with workstation?");
  assert.equal(asked.detail, "Folder ID libraries already exists here under folder label Libraries.");
  assert.deepEqual([asked.confirm, asked.cancel], ["Share", "Cancel"]);
  // Cancel leaves the usual refusal in the header and changes nothing.
  panel.cancelConfirmation();
  assert.equal(panel.view.confirmation, null);
  assert.equal(service.actionError, "Folder ID is already configured");
  assert.equal(shared, undefined);
  // Share keeps the devices already sharing; the core answers for set-sharing.
  panel.openForm("add-folder", offer);
  panel.acceptConfirmation();
  assert.deepEqual(Array.from(shared), ["libraries", "OPTI"]);
  assert.equal(saved, undefined);
  assert.equal(panel.submittedAction, "folder.set-sharing");
  // Picking the offer inside the Add form asks as well.
  panel.submittedAction = "";
  panel.view = { form: "add-folder", confirmation: null, draft: { folderId: "typed" } };
  assert.equal(panel.chooseFolderOffer(JSON.stringify(["libraries", "OPTI"])), true);
  assert.equal(panel.view.confirmation.args.offerDeviceId, "OPTI");
  assert.equal(panel.view.draft.folderId, "typed");
  // An offer that vanished before the answer changes nothing.
  shared = undefined;
  service.pendingFolderOffers = () => [];
  panel.acceptConfirmation();
  assert.equal(shared, undefined);
  assert.match(panel.error, /invitation changed or disappeared/);
});
