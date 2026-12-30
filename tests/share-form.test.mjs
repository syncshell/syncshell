import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import vm from "node:vm";

const read = path => readFileSync(new URL(`../${path}`, import.meta.url), "utf8");
const Sharing = vm.createContext({});
vm.runInContext(read("shared/Sharing.js").replace(".pragma library", ""), Sharing);
const plain = value => JSON.parse(JSON.stringify(value));

// The named functions of a QML file, run against a given state.
function part(path, names, state) {
  const context = vm.createContext({ Sharing, ...state });
  const source = read(path);
  for (const name of names)
    vm.runInContext(source.match(new RegExp(`^    function ${name}\\([^]*?^    }`, "m"))[0], context);
  return context;
}

test("the list takes over other changes and keeps its own", () => {
  const merged = (...lists) => plain(Sharing.merged(...lists));
  assert.deepEqual(merged(["A"], ["A"], ["A", "B"]), ["A", "B"]);
  assert.deepEqual(merged(["A", "B"], ["A", "B"], ["A"]), ["A"]);
  assert.deepEqual(merged([], ["A"], ["A", "B"]), ["B"]);
  assert.deepEqual(merged(["A", "C"], ["A"], ["A"]), ["A", "C"]);
  assert.deepEqual(merged(["A", "C"], ["A"], ["A", "C"]), ["A", "C"]);
});

test("omarchy: a share added elsewhere survives saving", () => {
  const folder = (...ids) => ({ id: "docs", devices: ["LOCAL", ...ids].map(deviceID => ({ deviceID })) });
  const form = part("hosts/omarchy/ui/BodyTabFoldersShareForm.qml", ["memberIds", "resetDraft", "reconcile"],
    { visible: true, submitting: false, syncthing: { localDeviceId: "LOCAL" }, folder: folder("A", "B"),
      draftFolderId: "", originalDeviceIds: [], draftDeviceIds: [] });
  form.resetDraft();
  form.draftDeviceIds = ["A"];
  form.folder = folder("A", "B", "C");
  form.reconcile();
  assert.deepEqual(plain(form.draftDeviceIds), ["A", "C"]);
  form.submitting = true;
  form.folder = folder("A", "B");
  form.reconcile();
  assert.deepEqual(plain(form.draftDeviceIds), ["A", "C"]);
});

test("illogical impulse: a share added elsewhere survives saving", () => {
  let members = ["A", "B"];
  const panel = part("hosts/illogical-impulse/controllers/PanelController.qml", ["reconcileShares"],
    { view: "share-folder", pending: null, originalShareIds: ["A", "B"], draft: { folderId: "docs", deviceIds: ["A"] },
      service: { folder: () => ({}), remoteDeviceIdsForFolder: () => members, folderIdsForDevice: () => [] } });
  members = ["A", "B", "C"];
  panel.reconcileShares();
  assert.deepEqual(plain(panel.draft.deviceIds), ["A", "C"]);
});

test("caelestia: a share added elsewhere survives saving", () => {
  const view = { form: "share-folder", confirmation: null,
    draft: { folderId: "docs", deviceIds: ["A"], originalDeviceIds: ["A", "B"] } };
  const panel = part("hosts/caelestia/controllers/PanelController.qml", ["reconcile"],
    { view, submittedAction: "", Model: { selectedId: () => "" }, update: () => {},
      draft: values => Object.assign(view.draft, values),
      service: { folders: [], remoteDevices: () => [], folder: () => ({}),
        remoteDeviceIdsForFolder: () => ["A", "B", "C"] } });
  panel.reconcile();
  assert.deepEqual(plain(view.draft.deviceIds), ["A", "C"]);
});
