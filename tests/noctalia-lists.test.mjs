// Luau does not run here: these keep the points that follow Omarchy in place.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";

const read = path => readFileSync(new URL(`../hosts/${path}`, import.meta.url), "utf8");
const dropdown = read("noctalia/ui/SharedWidgetDropdown.luau");
const controller = read("noctalia/controllers/PanelController.luau");

test("every open list has the surface of the host's menus", () => {
  assert.match(dropdown, /fill = "surface_container", border = "outline_variant", borderWidth = 1/);
  assert.match(dropdown, /Dropdown\.surface\("list-"/);
  assert.match(read("noctalia/ui/SharedWidgetMultiSelect.luau"), /Dropdown\.surface\("share-list-"/);
});

test("a list opens with the keyboard, and / goes to the search", () => {
  assert.match(dropdown, /state\.query, state\.cursor, state\.first = "", nil, nil\n\s+focus\(state, false\)/);
  assert.match(dropdown, /raw == "\/" then focus\(state, true\)/);
  assert.match(dropdown, /"To search press '\/'"/);
  // The first step back empties the search, the second closes the list.
  assert.match(dropdown, /if not state\.searching and query == "" then close\(\); return true end\s+search\(""\)/);
});

test("a row shows a 7 px dot and Omarchy's state on hover", () => {
  assert.match(read("noctalia/ui/UiConstants.luau"), /statusDot = 7\b/);
  assert.match(dropdown, /tooltip = row\.role and row\.description or nil/);
  const texts = read("omarchy/models/PanelModel.js").match(/function folderStateHelpText[^]*?\n}/)[0].match(/"[A-Z+]+ · [^"]+"/g);
  assert.equal(texts.length, 8);
  for (const text of texts) assert.ok(read("noctalia/models/PanelModel.luau").includes(text), text);
  const devices = read("noctalia/ui/BodyTabDevices.luau");
  for (const text of ["PAUSED · Connections disabled", "CONNECTED · Available"]) {
    assert.ok(read("omarchy/ui/BodyTabDevices.qml").includes(text), text);
    assert.ok(devices.includes(text), text);
  }
});

test("the view options lie over the list, and a click beside closes them", () => {
  assert.match(read("noctalia/NoctaliaPanel.luau"), /ViewOptions\.float\(controller, \{ scroll, bottom_ \}, controller\.viewOptions\)/);
  assert.match(read("noctalia/ui/BodyTabFoldersViewOptions.luau"), /"Close view options"[^]*?filtersOpen = false/);
});

test("refresh and rescan all stay visible for 1.5 s", () => {
  assert.match(controller, /local feedbackMs = 1500/);
  assert.match(controller, /refreshUntil = self\.host\.nowMs\(\) \+ feedbackMs/);
  assert.match(controller, /rescanUntil = self\.host\.nowMs\(\) \+ feedbackMs/);
  // The notice must also come when the answer takes longer than that.
  assert.match(controller, /refreshSucceeded = true; self:finishRefresh\(\)/);
  assert.match(read("noctalia/ui/FooterActions.luau"), /controller:rescanAllShown\(\)\s+and busy/);
});
