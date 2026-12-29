import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import vm from "node:vm";

const service = readFileSync(new URL(
  "../hosts/omarchy/OmarchyService.qml", import.meta.url), "utf8");
const panelController = readFileSync(new URL(
  "../hosts/omarchy/controllers/PanelController.qml", import.meta.url), "utf8");

function method(source, name) {
  const pattern = new RegExp(
    "^(\\s*)function " + name + "\\([^]*?^\\1}", "m");
  const match = source.match(pattern);
  assert.ok(match, name);
  return match[0];
}

let callback;
let request;
let prompt;
let failure;
let existingOffer;
let errorTimerRunning = false;
const context = vm.createContext({
  online: true,
  folderMutationBusy: false,
  homePath: "/home/test",
  Paths: { resolveFolderPath(path) { return path; } },
  noticeTimer: { stop() {} },
  rescanTracker: { reset() {} },
  core: { action(action, args, reply) {
    request = { action, args };
    callback = reply;
    return "request-id";
  } },
  clearFolderAction() { context.folderMutationBusy = false; },
  folderDirectoryRequired(args) { prompt = args; },
  failFolderAction(error) { failure = error; },
  folderOfferExists(args) { existingOffer = args; },
  errorTimer: {
    restart() { errorTimerRunning = true; },
    stop() { errorTimerRunning = false; },
  },
  localDeviceId: "local",
  devices: [{ deviceID: "workstation-id", name: "workstation" }],
  configuredFolder(id) { return id === "libraries" ? {
    devices: [{ deviceID: "local" }, { deviceID: "server-id" }],
  } : null; },
  folderLabel(id) { return id; },
});
context.root = context;
vm.runInContext(method(service, "runFolderAction")
  + "\n" + method(service, "addFolder")
  + "\n" + method(service, "setFolderError")
  + "\n" + method(service, "shareFolderWithOffer"), context);

const devices = ["chronos"];
assert.equal(context.addFolder("/tmp/missing", "Shared", "offer", devices,
  "chronos"), true);
devices.push("another-device");
assert.equal(request.args.createDirectory, false);
assert.deepEqual(Array.from(request.args.deviceIds), ["chronos"]);
callback(false, null, { code: "path_missing" });
assert.equal(context.folderMutationBusy, false);
assert.equal(prompt.path, "/tmp/missing");
assert.equal(failure, undefined);

prompt = null;
context.addFolder("/tmp/blocked", "Shared", "offer", [], "");
callback(false, null, { code: "path_unavailable" });
assert.equal(prompt, null);
assert.equal(failure.code, "path_unavailable");

context.folderMutationBusy = false;
context.addFolder("/tmp/missing", "Shared", "offer", [], "", true);
assert.equal(request.args.createDirectory, true);
callback(false, null, { code: "path_missing" });
assert.equal(prompt, null);
assert.equal(failure.code, "path_missing");

// An offer for a folder that is already here cannot be added: the panel is
// asked to share the folder instead. Without an offer the refusal stands.
failure = undefined;
context.folderMutationBusy = false;
context.addFolder("/tmp/libraries", "Libraries", "libraries", ["workstation-id"],
  "workstation-id");
callback(false, null, { code: "folder_exists" });
assert.equal(context.folderMutationBusy, false);
assert.equal(existingOffer.folderId, "libraries");
assert.equal(existingOffer.pendingDeviceId, "workstation-id");
assert.equal(failure, undefined);

existingOffer = undefined;
context.addFolder("/tmp/libraries", "Libraries", "libraries", [], "");
callback(false, null, { code: "folder_exists" });
assert.equal(existingOffer, undefined);
assert.equal(failure.code, "folder_exists");

// Sharing with the offering device keeps the devices already sharing.
context.folderMutationBusy = false;
assert.equal(context.shareFolderWithOffer("libraries", "workstation-id"), true);
assert.equal(request.action, "folder.set-sharing");
assert.equal(request.args.folderId, "libraries");
assert.deepEqual(Array.from(request.args.deviceIds),
  ["workstation-id", "server-id"]);
context.folderMutationBusy = false;
assert.equal(context.shareFolderWithOffer("gone", "workstation-id"), false);
assert.equal(context.folderMutationError,
  "The selected folder is no longer configured");

// A failed action is a one-off: its message is timed, and clearing it stops
// the timer.
assert.equal(errorTimerRunning, true);
context.setFolderError("");
assert.equal(errorTimerRunning, false);
assert.match(service, /property Timer errorTimer: Timer \{\s+interval: UiConstants\.NOTICE_VISIBLE_MS\s+repeat: false\s+onTriggered: root\.folderMutationError = ""/);
assert.doesNotMatch(service.replace(method(service, "setFolderError"), ""),
  /folderMutationError = [^\n]*;/);

let submitted;
let shared;
let shownError;
const controller = vm.createContext({
  opened: true,
  addOpen: true,
  folderConfirmAction: "",
  folderConfirmId: "",
  folderConfirmDeviceId: "",
  folderConfirmLabel: "",
  folderCreationArgs: null,
  JSON,
  closeTransientPopupsRequested() {},
  focusPanelRequested() {},
  focusAddPathRequested() {},
  PanelModel: { deviceName(devices, id) { return id === "workstation-id" ? "workstation" : "?"; } },
  pendingOfferRows: [
    { value: JSON.stringify(["new", "workstation-id"]), existing: false },
    { value: JSON.stringify(["libraries", "workstation-id"]), existing: true },
  ],
  folderById(id) { return id === "libraries" ? { id } : null; },
  openAddFolder() { controller.addFormOpened = true; },
  applyPendingFolder() {},
  Qt: { callLater() {} },
  syncthing: {
    devices: [],
    folderMutationBusy: false,
    addFolder(...args) { submitted = args; return true; },
    shareFolderWithOffer(...args) { shared = args; return true; },
    setFolderError(message) { shownError = message; },
    clearFolderMutationMessage() { shownError = ""; },
  },
});
controller.root = controller;
vm.runInContext(method(panelController, "onFolderDirectoryRequired") + "\n"
  + method(panelController, "onFolderOfferExists") + "\n"
  + method(panelController, "pendingOfferRow") + "\n"
  + method(panelController, "requestOfferShare") + "\n"
  + method(panelController, "acceptPendingFolderOffer") + "\n"
  + method(panelController, "cancelFolderAction") + "\n"
  + method(panelController, "declineFolderAction") + "\n"
  + method(panelController, "confirmFolderAction"), controller);

// Accepting an offer for a new folder opens the Add form; for a folder that
// is already here it asks to share that folder, and Share shares it.
controller.addOpen = false;
controller.acceptPendingFolderOffer(JSON.stringify(["new", "workstation-id"]));
assert.equal(controller.addFormOpened, true);
assert.equal(controller.folderConfirmAction, "");
controller.addFormOpened = false;
controller.acceptPendingFolderOffer(
  JSON.stringify(["libraries", "workstation-id"]));
assert.equal(controller.addFormOpened, false);
assert.equal(controller.folderConfirmAction, "share-offer");
assert.equal(controller.folderConfirmLabel, "workstation");
controller.confirmFolderAction();
assert.deepEqual(Array.from(shared), ["libraries", "workstation-id"]);
assert.equal(controller.currentFolderId, "libraries");
assert.equal(controller.folderConfirmAction, "");

// Cancel leaves the refusal as the usual error; a dialog the panel drops itself
// stays silent.
shared = undefined;
controller.acceptPendingFolderOffer(
  JSON.stringify(["libraries", "workstation-id"]));
controller.cancelFolderAction();
assert.equal(shownError, "");
controller.acceptPendingFolderOffer(
  JSON.stringify(["libraries", "workstation-id"]));
controller.declineFolderAction();
assert.equal(shownError, "Folder ID is already configured");
assert.equal(shared, undefined);
assert.equal(controller.folderConfirmAction, "");

// The Add form reaches the same dialog when the core refuses its offer.
controller.addOpen = true;
controller.addSubmissionPending = true;
controller.onFolderOfferExists({
  folderId: "libraries", pendingDeviceId: "workstation-id",
});
assert.equal(controller.addSubmissionPending, false);
assert.equal(controller.folderConfirmAction, "share-offer");
controller.confirmFolderAction();
assert.equal(controller.addOpen, false);
assert.deepEqual(Array.from(shared), ["libraries", "workstation-id"]);
controller.addOpen = true;
const original = {
  path: "/tmp/original", label: "Original", folderId: "offer",
  deviceIds: ["chronos"], pendingDeviceId: "chronos",
};
controller.onFolderDirectoryRequired(original);
assert.equal(controller.folderConfirmAction, "create");
controller.cancelFolderAction();
assert.equal(submitted, undefined);
assert.equal(controller.folderCreationArgs, null);

controller.onFolderDirectoryRequired(original);
controller.addPathText = "/tmp/edited";
controller.confirmFolderAction();
assert.deepEqual(Array.from(submitted), [
  "/tmp/original", "Original", "offer", ["chronos"], "chronos", true,
]);
assert.equal(controller.folderCreationArgs, null);
assert.equal(controller.addSubmissionPending, true);
controller.opened = false;
controller.onFolderDirectoryRequired(original);
assert.equal(controller.folderCreationArgs, null);
console.log("folder creation confirmation tests passed");

// Return in "Folder ID" must obey the same rule as the disabled button: an
// empty directory would become the home directory.
const added = [];
const form = vm.createContext({
  syncthing: { online: true, folderMutationBusy: false,
    addFolder(path) { added.push(path); return true; } },
  addPathText: "", addLabelText: "", addIdText: "generated-id",
  selectedDeviceIds: [], selectedPendingDeviceId() { return ""; },
  pathLabel(path) { return path; },
});
vm.runInContext(method(panelController, "submitAddFolder"), form);
for (const [path, id, online] of [["", "id", true], ["   ", "id", true],
  ["/tmp/a", " ", true], ["/tmp/a", "id", false]]) {
  form.addPathText = path;
  form.addIdText = id;
  form.syncthing.online = online;
  form.submitAddFolder();
}
assert.deepEqual(added, []);
form.addPathText = " /tmp/a ";
form.addIdText = "id";
form.syncthing.online = true;
form.submitAddFolder();
// The core refuses it; "/tmp/a" is another directory.
assert.deepEqual(added, [" /tmp/a "]);
const paths = vm.createContext({});
vm.runInContext(readFileSync(new URL("../shared/Paths.js", import.meta.url), "utf8").replace(".pragma library", ""), paths);
assert.equal(paths.resolveFolderPath(" /tmp/a ", "/home/me"), "/tmp/a ");
assert.equal(paths.resolveFolderPath(" ~/a", "/home/me"), "/home/me/a");

// The new folder is chosen once it exists: a refused one must not replace the
// folder on show.
const list = vm.createContext({
  currentFolderId: "old", newFolderId: "", folderRows: [{ id: "old" }],
  folderById(id) { return list.folderRows.find((row) => row.id === id); },
  syncthing: { online: true, folderMutationBusy: false, addFolder() { return true; } },
  addPathText: "/tmp/a", addLabelText: "", addIdText: " new ",
  selectedDeviceIds: [], selectedPendingDeviceId() { return ""; },
  pathLabel(path) { return path; },
});
vm.runInContext(method(panelController, "submitAddFolder") + "\n"
  + method(panelController, "ensureCurrentFolder"), list);
list.submitAddFolder();
list.ensureCurrentFolder();
assert.equal(list.currentFolderId, "old");
list.folderRows = [{ id: "old" }, { id: "new" }];
list.ensureCurrentFolder();
assert.equal(list.currentFolderId, "new");
list.currentFolderId = "old";
list.ensureCurrentFolder();
assert.equal(list.currentFolderId, "old");

// A folder that is gone leaves none selected, and its sharing form closes.
list.folderShareOpen = true;
list.folderRows = [{ id: "new" }];
list.ensureCurrentFolder();
assert.equal(list.currentFolderId, "old");
assert.equal(list.folderShareOpen, false);
list.folderRows = [];
list.ensureCurrentFolder();
list.folderRows = [{ id: "new" }];
list.ensureCurrentFolder();
assert.equal(list.currentFolderId, "new");
