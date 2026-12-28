// One file is "1 file" on every host, and so is every other thing counted.
import assert from "node:assert/strict";
import { globSync, readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import test from "node:test";
import vm from "node:vm";

const base = fileURLToPath(new URL("../", import.meta.url));
const read = path => readFileSync(base + path, "utf8");
const load = path => {
  const context = vm.createContext({});
  vm.runInContext(read(path).replace(/^\.\w.*$/gm, ""), context);
  return context;
};
const qml = ["omarchy", "dux-shell", "caelestia", "illogical-impulse"], hosts = [...qml, "noctalia"];
const models = Object.fromEntries(qml.map(host => [host, load(`hosts/${host}/models/PanelModel.js`)]));

// The folder card's line, as each model wants its folder.
function meta(host, files, { shared = true, fresh = true } = {}) {
  if (host === "omarchy")
    return models.omarchy.folderMeta({ label: "p", sharedDeviceCount: shared ? 1 : 0, globalFiles: files, globalBytes: 1 }, false);
  return models[host].folderMeta({ id: "p", path: "/p", devices: shared ? [{ id: "remote" }] : [],
    status: { state: "idle", globalFiles: files, globalBytes: 1 } }, fresh, "local", false);
}

test("a folder with one file says so", () => {
  for (const host of qml) {
    assert.deepEqual([0, 1, 2].map(files => meta(host, files)), ["0 files · 1 B", "1 file · 1 B", "2 files · 1 B"], host);
    assert.equal(meta(host, 1, { shared: false }), "1 file · local only", host);
    assert.equal(models[host].fileCount(undefined), "0 files", host);
  }
  for (const host of qml.slice(1))
    assert.equal(meta(host, 1, { fresh: false }), "Last reported: 1 file · 1 B", host);
  assert.match(read("hosts/noctalia/models/PanelModel.luau"),
    /function Model\.fileCount\(value\)\s+return Model\.count\(value\) \.\. \(value == 1 and " file" or " files"\)/);
});

test("the header counts its files the same way", () => {
  for (const host of hosts)
    assert.match(read(`hosts/${host}/ui/Header.${host === "noctalia" ? "luau" : "qml"}`), /Tracked"[^\n]*(\n[^\n]*)?fileCount\(/, host);
});

test("no host puts a fixed plural behind a number", () => {
  const plural = /(?:\+|\.\.) *"(?: [a-z]+)* (?:files|items|folders|devices|errors|shares|requests)\b/;
  for (const host of hosts)
    for (const file of globSync(`hosts/${host}/**/*.{qml,js,luau}`, { cwd: base }))
      for (const line of read(file).split("\n"))
        assert.doesNotMatch(line, plural, `${file}: ${line.trim()}`);
});

test("one share is not called shares", () => {
  const text = ids => load("hosts/illogical-impulse/models/ActionModel.js").successText("device.remove-folder-shares", { folderIds: ids }, "phone");
  assert.equal(text(["a"]), "Removed 1 share from phone; files were kept");
  assert.equal(text(["a", "b"]), "Removed 2 shares from phone; files were kept");
});

test("a paused folder never names a size, also while Syncthing is stopped", () => {
  const status = { state: "idle", globalFiles: 0, globalBytes: 0 };
  for (const host of ["dux-shell", "caelestia", "illogical-impulse"]) {
    const meta = (extra, fresh) => models[host].folderMeta({ id: "p", path: "/p", devices: [], status, ...extra }, fresh, "local", false);
    for (const fresh of [true, false]) {
      assert.equal(meta({ paused: true }, fresh), "Syncing paused", host);
      // As on Omarchy, an error comes first.
      assert.equal(meta({ paused: true, status: { ...status, error: "marker missing", problem: true } }, fresh), "marker missing", host);
    }
    assert.match(meta({}, false), /^Last reported: /, host);
  }
  // The number on the tab is that of the list below it, also while stopped.
  const tab = readFileSync(new URL("../hosts/caelestia/ui/SyncshellPanelPopup.qml", import.meta.url), "utf8");
  assert.match(tab, /"Folders \(" \+ root\.controller\.service\.folders\.length \+ "\)"/);
});
