// Luau does not run here: these keep the points that follow Omarchy in place.
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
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
  assert.match(dropdown, /state\.query, state\.cursor, state\.top, state\.reveal = "", nil, nil, true\n\s+focus\(state, false\)/);
  assert.match(dropdown, /raw == "\/" then focus\(state, true\)/);
  assert.match(dropdown, /"To search press '\/'"/);
  // The first step back empties the search, the second closes the list.
  assert.match(dropdown, /if not state\.searching and query == "" then close\(\); return true end\s+search\(""\)/);
});

test("a row shows a 7 px dot, and the dot Omarchy's state on hover", () => {
  assert.match(read("noctalia/ui/UiConstants.luau"), /statusDot = 7\b/);
  // Only a 15 px square around the dot shows it, and it marks the row as well.
  assert.match(read("noctalia/ui/UiConstants.luau"), /statusSquare = 15\b/);
  assert.match(dropdown, /statusDot\("dot-" \.\. row\.id, Palette\.roles\[row\.role\], row\.description, hover\)/);
  assert.equal(dropdown.match(/tooltip = /g).length, 3, "the trigger, the dot, and a row only for its info sign");
  assert.match(dropdown, /onHover = hover, tooltip = row\.info }/);
  const texts = read("omarchy/models/PanelModel.js").match(/function folderStateHelpText[^]*?\n}/)[0].match(/"[A-Z+ ]+ · [^"]+"/g);
  assert.equal(texts.length, 10);
  for (const text of texts) assert.ok(read("noctalia/models/PanelModel.luau").includes(text), text);
  const devices = read("noctalia/ui/BodyTabDevices.luau");
  for (const text of ["PAUSED · Connections disabled", "CONNECTED · Available"]) {
    assert.ok(read("omarchy/models/PanelModel.js").includes(text), text);
    assert.ok(devices.includes(text), text);
  }
});

test("the view options lie over the list, and a click beside closes them", () => {
  assert.match(read("noctalia/NoctaliaPanel.luau"), /ViewOptions\.float\(controller, \{ scroll, bottom_ \}, controller\.viewOptions\)/);
  assert.match(read("noctalia/ui/BodyTabFoldersViewOptions.luau"), /"Close view options"[^]*?filtersOpen = false/);
  // On the search field that click sets the caret as well.
  assert.match(read("noctalia/ui/BodyTabFoldersViewOptions.luau"), /"Search folders"[^]*?searchNext = true/);
  assert.match(dropdown, /focus\(state, not held and state\.searchNext == true\)/);
});

test("a click beside an open list closes it", () => {
  const panel = read("noctalia/NoctaliaPanel.luau");
  assert.match(panel, /tree\.props\.onClick, body\.props\.onClick = close, close/);
  for (const file of ["Dropdown", "MultiSelect"])
    assert.match(read(`noctalia/ui/SharedWidget${file}.luau`), /controller\.openList = \{/, file);
});

test("a long list scrolls instead of paging, and builds only the rows near the view", () => {
  for (const file of ["Dropdown", "MultiSelect"])
    assert.doesNotMatch(read(`noctalia/ui/SharedWidget${file}.luau`), /pageSize|" of "/, file);
  assert.match(dropdown, /ui\.scroll\(\{[^\n]*revealKey = reveal/);
  assert.match(dropdown, /for index = top, last do/);
  // A closed list builds none.
  assert.match(read("noctalia/ui/BodyTabFoldersSelector.luau"), /open and Model\.folderRows\([^\n]*\) or \{\}/);
});

test("refresh and rescan all stay visible for 1.5 s", () => {
  assert.match(controller, /local feedbackMs = 1500/);
  assert.match(controller, /refreshUntil = self\.host\.nowMs\(\) \+ feedbackMs/);
  assert.match(controller, /rescanUntil = self\.host\.nowMs\(\) \+ feedbackMs/);
  // The notice must also come when the answer takes longer than that.
  assert.match(controller, /refreshSucceeded = true; self:finishRefresh\(\)/);
  // Its result waits until the button is done.
  assert.match(controller, /rescanAllShown\(\) then self\.view\.heldNotice = notice\.text/);
  assert.match(controller, /v\.rescanUntil = nil; changed = true\s+if v\.heldNotice then self:notice\(v\.heldNotice/);
  assert.match(read("noctalia/ui/FooterActions.luau"), /controller:rescanAllShown\(\)\s+and busy/);
});

test("accepting a request for a folder that is already here asks to share it", () => {
  const lift = name => controller.match(new RegExp(`function Controller:${name}\\([^]*?\n(?=end\n)`))[0];
  const ask = lift("askOfferShare");
  // The words of all hosts; this one cannot set a name in bold.
  assert.match(ask, /"Share the folder " \.\. Model\.folderLabel\(folder\) \.\. " with " \.\. by \.\. "\?\\n\\nFolder ID " \.\. folder\.id\s+\.\. " already exists here under folder label " \.\. label \.\. "\."/);
  assert.match(read("noctalia/models/ActionModel.luau"), /\["folder\.set-sharing"\] = { "Share" }/);
  // The check mark, the form's source list and its button all ask, before
  // the form could refuse.
  assert.match(lift("openForm"), /kind == "acceptFolder" and self:askOfferShare\(target\.id, target\.deviceId\) then return end[^]*local form = /);
  assert.match(lift("submitForm"), /self:askOfferShare\([^]*Form\.problem\(/);
  assert.match(read("noctalia/ui/BodyTabFoldersAddForm.luau"), /controller:askOfferShare\(offer\.id, offer\.deviceId\) then return end\s+form\.selected = /);
  // A request that vanished before the answer changes nothing.
  assert.match(lift("acceptConfirmation"), /not Form\.offer\(self\.snapshot, confirm\.offer\)[^]*return\s+end\s+self:send\(/);
  assert.match(lift("cancel"), /confirm\.offer then self:notice\("Folder ID is already configured", "error"\)/);
});

// Luau takes a local function that comes later for a missing global.
test("a local function is defined above its first use", () => {
  const root = new URL("../hosts/noctalia/", import.meta.url);
  const late = [];
  for (const file of readdirSync(root, { recursive: true }).filter(name => name.endsWith(".luau"))) {
    const lines = readFileSync(new URL(file, root), "utf8").split("\n");
    lines.forEach((line, at) => {
      const name = line.match(/^local function (\w+)/)?.[1];
      if (name && lines.slice(0, at).some(before => !before.trim().startsWith("--")
          && new RegExp(`(?<![\\w.:"])${name}\\s*\\(`).test(before)))
        late.push(`${file}: ${name}`);
    });
  }
  assert.deepEqual(late, []);
});
