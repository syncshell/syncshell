import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import vm from "node:vm";

const read = path => readFileSync(new URL("../hosts/illogical-impulse/" + path, import.meta.url), "utf8");
const source = read("controllers/PanelController.qml");
const method = name => source.match(new RegExp("^    function " + name + "\\([^]*?^    }", "m"))[0];
const model = vm.createContext({});
vm.runInContext(read("models/PanelModel.js").replace(/^\.pragma library\n/, ""), model);

test("an offer for a folder that is already here asks to share it", () => {
  let shared;
  let saved;
  let opened = false;
  const offer = { folderId: "libraries", deviceId: "OPTI", label: "libraries", existing: true };
  const service = { actionError: "", busy: false, pendingDevices: [],
    folders: [{ id: "libraries", path: "/home/me/books" }], folder() { return this.folders[0]; },
    folderLabel: () => "Libraries", deviceName: () => "workstation",
    setFolderSharing(...args) { saved = args; return true; },
    shareFolderWithOffer(...args) { shared = args; return true; } };
  const panel = vm.createContext({ Model: model, service, pending: false, blocked: false,
    confirmation: null, formVisible: false, submitted: null, error: "",
    view: "", draftGeneration: 0,
    ActionModel: { successText: () => "" },
    FormModel: { folderDraft: value => value },
    begin() { opened = true; return true; }, generateFolderId() {},
    focusRequested() {}, restoreTrigger() {}, targetLabel: () => "Libraries" });
  for (const name of ["askOfferShare", "addFolder", "requestConfirmation", "cancelConfirmation", "acceptConfirmation",
    "run", "execute", "chooseFolderOffer"])
    vm.runInContext(method(name), panel);
  // The row says the folder is here, and the checkmark asks instead of
  // opening the Add form.
  const rows = model.offerOptions([offer, { folderId: "new", deviceId: "OPTI" }], () => "workstation");
  assert.deepEqual(Array.from(rows, row => row.trailing), ["(by workstation)", "(by workstation)"]);
  assert.deepEqual(Array.from(rows, row => row.info), ["This folder already exists here.\nAccepting shares it with workstation.", ""]);
  panel.addFolder(offer);
  assert.equal(opened, false);
  assert.equal(panel.confirmation.title, "Share the folder <b>books</b> with workstation?");
  assert.equal(panel.confirmation.detail, "Folder ID libraries already exists here under folder label Libraries.");
  assert.deepEqual([panel.confirmation.confirm, panel.confirmation.cancel], ["Share", "Cancel"]);
  // Cancel leaves the usual refusal in the header and changes nothing.
  panel.cancelConfirmation();
  assert.equal(panel.confirmation, null);
  assert.equal(service.actionError, "Folder ID is already configured");
  assert.equal(shared, undefined);
  // Share keeps the devices already sharing; the core answers for set-sharing.
  panel.addFolder(offer);
  assert.equal(panel.acceptConfirmation(false), true);
  assert.deepEqual(Array.from(shared), ["libraries", "OPTI"]);
  assert.equal(saved, undefined);
  assert.equal(panel.submitted.action, "folder.set-sharing");
  // Picking the offer inside the Add form asks as well.
  panel.submitted = null;
  panel.view = "add-folder";
  panel.offerRows = rows;
  assert.equal(panel.chooseFolderOffer(rows[0].id), true);
  assert.equal(panel.confirmation.args.offerDeviceId, "OPTI");
  // A new folder still opens the Add form.
  panel.confirmation = null;
  panel.addFolder({ folderId: "new", deviceId: "OPTI" });
  assert.equal(opened, true);
});

test("a failed action's message expires like a notice", () => {
  assert.match(read("IllogicalService.qml"),
    /property Timer errorTimer: Timer \{\s+interval: 10000\s+onTriggered: root\.actionError = ""\s+\}\s+onActionErrorChanged: if \(actionError\) errorTimer\.restart\(\)/);
});
