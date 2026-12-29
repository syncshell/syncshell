import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import vm from "node:vm";

const model = vm.createContext({});
vm.runInContext(readFileSync(new URL(
  "../hosts/illogical-impulse/models/PanelModel.js", import.meta.url), "utf8")
  .replace(/^\.pragma library\n/, ""), model);

// An idle folder that needs items is not syncing: the core says whether it
// waits for the user or for a device.
test("an out-of-sync folder is not shown as syncing", () => {
  const folder = status => ({ id: "one", path: "/work/docs", label: "docs", status });
  const override = folder({ state: "idle", needTotalItems: 1, outOfSync: "override" });
  const revert = folder({ state: "idle", outOfSync: "revert" });
  const waiting = folder({ state: "idle", needTotalItems: 2, outOfSync: "waiting" });
  assert.equal(model.folderStatus(folder({ state: "syncing", needTotalItems: 1 }), true, false, false), "SYNCING");
  assert.equal(model.folderStatus(override, true, false, false), "OUT OF SYNC");
  assert.equal(model.folderStatus(revert, true, false, false), "OUT OF SYNC");
  assert.equal(model.folderStatus(waiting, true, false, false), "WAITING");
  assert.equal(model.folderStatus(override, true, true, false), "SYNCING");
  // One failed file marks the folder, but does not hide that the rest still syncs.
  const mixed = folder({ state: "syncing", needTotalItems: 2, pullErrors: 1, problem: true });
  assert.equal(model.folderStatus(mixed, true, false, false), "SYNCING");
  assert.deepEqual(JSON.parse(JSON.stringify(model.folderOptions([mixed], true, null, "name", "", null).map(row => [row.group, row.status, row.role]))), [["errors", "SYNCING", "danger"]]);
  assert.equal(model.folderStatus(folder({ state: "idle", needTotalItems: 1, outOfSync: "waiting", pullErrors: 1, problem: false }), true, false, false), "WAITING");
  assert.deepEqual(["OUT OF SYNC", "WAITING"].map(model.folderStateRole), ["warning", "warning"]);
  assert.deepEqual([override, waiting].map(f => model.folderGroup(f, true)), ["errors", "active"]);
  assert.equal(model.folderMeta(override, true, "local", false), "Remote changes · override in Web UI");
  assert.equal(model.folderMeta(revert, true, "local", false), "Local changes · revert in Web UI");
  assert.equal(model.folderMeta(waiting, true, "local", false), "2 items remaining · no device has them");
  assert.deepEqual([override, waiting].map(f => model.folderDisplay(f, true, false).label), ["Out of sync", "Waiting"]);
  assert.equal(model.folderDisplay(override, true, false).syncing, false);
});

test("the bar icon marks a folder that waits for the user", () => {
  const state = over => ({ phase: "ready", online: true, lifecycle: {}, folderProblemCount: 0,
    syncingFolderCount: 0, outOfSyncFolderCount: 0, busy: false, ...over });
  assert.equal(model.iconVariant(state({})), "default");
  assert.equal(model.iconVariant(state({ syncingFolderCount: 1 })), "sync");
  assert.equal(model.iconVariant(state({ outOfSyncFolderCount: 1, syncingFolderCount: 1 })), "notify");
});
