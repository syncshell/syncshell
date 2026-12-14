import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import vm from "node:vm";

const panel = readFileSync(new URL(
  "../hosts/omarchy/OmarchyPanel.qml", import.meta.url), "utf8");
const handler = panel.match(/^\s*onPressed:\s*([^\n]+)/m);
assert.ok(handler, "bar button press handler exists");

for (const [name, button] of [["left", 1], ["right", 2]]) {
  test(`${name} click toggles the panel without refreshing`, () => {
    let opened = false;
    let refreshes = 0;
    const press = vm.runInNewContext(
      `(buttonCode) => { ${handler[1]}; }`, {
        root: {
          toggle() { opened = !opened; },
          syncthing: { refresh() { refreshes++; } },
        },
        Qt: { LeftButton: 1, RightButton: 2 },
      });
    press(button);
    assert.equal(opened, true);
    press(button);
    assert.equal(opened, false);
    assert.equal(refreshes, 0);
  });
}

// The bar icon and tooltip: arrows mean a transfer that ends by itself, the
// exclamation mark a folder that waits for the user.
const service = readFileSync(new URL(
  "../hosts/omarchy/OmarchyService.qml", import.meta.url), "utf8");
const controller = readFileSync(new URL(
  "../hosts/omarchy/controllers/PanelController.qml", import.meta.url), "utf8");
const body = (source, name) => source.match(new RegExp(
  "^    readonly property string " + name + ": \\{([^]*?)^    \\}", "m"))[1];
function bar(counts) {
  const syncthing = { canUseRuntime: true, phase: "online", serviceAvailable: true,
    serviceActive: true, installationState: "existing",
    folderProblemCount: 0, outOfSyncFolderCount: 0, syncingFolderCount: 0,
    waitingFolderCount: 0, syncingFiles: [], ...counts };
  syncthing.summaryText = vm.runInNewContext("(" + service.match(
    /^    function summary\(\) \{[^]*?^    \}/m)[0] + ")()", syncthing);
  const root = { syncthing, hasProblems: syncthing.folderProblemCount > 0,
    busy: syncthing.syncingFolderCount > 0 };
  root.syncInProgress = root.busy;
  root.iconVariant = vm.runInNewContext(`(function () {${body(controller, "iconVariant")}})()`, root);
  return [root.iconVariant, vm.runInNewContext(`(function () {${body(controller, "tooltip")}})()`, root)];
}

test("an idle folder that needs items does not show the sync arrows", () => {
  assert.deepEqual(bar({}), ["default", "Syncthing: Up to date"]);
  assert.deepEqual(bar({ syncingFolderCount: 1 }), ["sync", "Syncthing: Sync in progress..."]);
  assert.deepEqual(bar({ outOfSyncFolderCount: 1 }), ["notify", "Syncthing: 1 folder out of sync"]);
  assert.deepEqual(bar({ outOfSyncFolderCount: 2, syncingFolderCount: 1 }),
    ["notify", "Syncthing: 2 folders out of sync"]);
  assert.deepEqual(bar({ waitingFolderCount: 1 }), ["default", "Syncthing: 1 folder waiting for a device"]);
  assert.deepEqual(bar({ folderProblemCount: 1, outOfSyncFolderCount: 1 }),
    ["notify", "Syncthing: 1 folder problem"]);
});
