// The points Ilya checked by hand on Dux, held on Caelestia: lists, hover
// texts, tab height and the footer's feedback follow Omarchy.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import vm from "node:vm";

const read = path => readFileSync(new URL(`../hosts/${path}`, import.meta.url), "utf8");
const ui = name => read(`caelestia/ui/${name}.qml`);
const load = path => {
  const context = vm.createContext({});
  vm.runInContext(read(path).replace(/^\.\w.*$/gm, ""), context);
  return context;
};
const model = load("caelestia/models/PanelModel.js"), omarchy = load("omarchy/models/PanelModel.js");

test("rows carry Omarchy's words and colors for every state", () => {
  for (const state of ["SYNCED", "LINKED", "SYNCING", "SCANNING", "SCAN+SYNC", "UNLINKED", "UNKNOWN", "ERROR", "OUT OF SYNC", "WAITING"])
    assert.equal(model.stateHelp(state), omarchy.folderStateHelpText(state));
  const devices = read("omarchy/models/PanelModel.js");
  for (const state of ["CONNECTED", "PAUSED", "DISCONNECTED"]) assert.ok(devices.includes(`return "${model.deviceStateHelp(state)}"`), state);
  const folder = { id: "a", label: "A", path: "/a", status: { state: "idle" } };
  const [row] = model.options([folder], "", model.initialView().filters, "name", true);
  assert.deepEqual([row.status, row.role, row.help], ["SYNCED", "success", "SYNCED · Up to date"]);
  const [device] = model.options([{ id: "D", name: "nas", paused: true }], "", null, "name", true);
  assert.deepEqual([device.role, device.help], ["warning", "PAUSED · Connections disabled"]);
});

test("a list has one search row, one line per entry and a visible frame", () => {
  const list = ui("SharedWidgetDropdown");
  assert.match(list, /hint: activeFocus \? "" : "To search press '\/'"/);
  assert.match(list, /icon: "tune"\s+help: "Filter and sort folders"/);
  assert.doesNotMatch(list, /results"|modelData\.detail/);
  assert.match(list, /implicitWidth: 7\s+implicitHeight: 7\s+radius: 3\.5/);
  assert.match(list, /border\.width: 1\s+border\.color: Colours\.palette\.m3outline\n/);
  // Paths and IDs are searched, not shown; other forms name neither.
  for (const file of ["BodyPendingRequests", "BodyTabFoldersAddForm", "BodyTabFoldersShareForm", "BodyTabDevicesAddForm", "BodyTabDevicesFoldersForm"])
    assert.doesNotMatch(ui(file), /detail:/, file);
});

test("the list has the keys, / searches and Escape leaves the search first", () => {
  const list = ui("SharedWidgetDropdown"), body = list.match(/^        function handleKey\([^]*?^        }/m)[0];
  const press = (state, event) => {
    const did = [], root = { searchable: true, filterController: {}, filtersOpen: false, query: "", filtered: [{ value: "a" }, { value: "b" }],
      select: value => did.push(`select ${value}`), ...state };
    const context = vm.createContext({ root, Qt: { Key_Escape: 1, Key_Right: 2, Key_Down: 3, Key_Up: 4, Key_Return: 5, Key_Enter: 6, Key_Space: 7 },
      list: { currentIndex: 0, count: 2, forceActiveFocus: () => did.push("list") }, search: { forceActiveFocus: () => did.push("search") },
      viewOptions: { focusFirst: () => did.push("filters") }, close: () => did.push("close"), leaveFilters: () => did.push("leave filters") });
    vm.runInContext(`${body}\nhandleKey(${JSON.stringify({ text: "", key: 0, ...event })}, ${!!event.editing})`, context);
    return [...did, root.query].join();
  };
  assert.equal(press({}, { text: "/" }), "search,");
  assert.equal(press({ searchable: false }, { text: "/" }), "");
  assert.equal(press({ query: "x" }, { key: 1, editing: true }), "list,");
  assert.equal(press({ query: "x" }, { key: 1 }), "list,");
  assert.equal(press({}, { key: 1 }), "close,");
  assert.equal(press({ filtersOpen: true }, { key: 1 }), "leave filters,");
  assert.equal(press({}, { text: "l" }), "filters,");
  assert.equal(press({}, { key: 5 }), "select a,");
  // In the search field these are letters.
  assert.equal(press({ query: "x" }, { text: "q", editing: true }), "x");
  assert.match(list, /onOpened: {\s+root\.query = "";[^}]*?list\.forceActiveFocus\(\);/);
});

test("the filter button is marked only while the view is not the usual one", () => {
  const view = model.initialView();
  assert.equal(model.defaultView(view), true);
  assert.equal(model.defaultView({ ...view, sort: "errors" }), false);
  assert.equal(model.defaultView({ ...view, filters: ["ready"] }), false);
});

test("the view options lie over the list, with checkboxes and radio buttons", () => {
  const options = ui("BodyTabFoldersViewOptions"), list = ui("SharedWidgetDropdown"), choice = ui("SharedWidgetChoice");
  assert.match(options, /id: allChoice[^]*?mixed: !root\.all && root\.count > 0/);
  assert.equal(options.match(/radio: true/g).length, 1);
  assert.match(options, /Layout\.alignment: Qt\.AlignRight[^]*?caption: "Reset defaults"/);
  assert.match(choice, /"indeterminate_check_box" : root\.checked \? "check_box" : "check_box_outline_blank"/);
  assert.match(list, /id: filtersLayer\s+anchors\.fill: parent\s+visible: !!root\.filterController && root\.filtersOpen/);
  // A press beside them closes only them: the menu covers the panel meanwhile.
  assert.match(list, /covers: root\.filtersOpen && !!root\.boundary/);
  assert.match(list, /onClicked: event => {[^]*?menu\.leaveFilters\(\);\s+if \(searching\)\s+search\.forceActiveFocus\(\);/);
  // The count shows only while something is hidden, as in Omarchy.
  assert.match(list, /visible: root\.filtered\.length < root\.totalCount/);
});

test("the panel starts on a whole pixel, whatever its height and icon", () => {
  for (const height of [617, 618, 618.4, 2000])
    for (const center of [30, 300.5, 401, 700.25]) {
      const page = model.geometry(400, height, 1100, 900, center, 12), top = page.center - page.height / 2;
      assert.ok(Math.abs(top - Math.round(top)) < 1e-9, `${height} at ${center}: ${top}`);
      assert.ok(top >= 0 && top + page.height <= 876);
    }
});

test("every tab is as high as its own content", () => {
  const panel = ui("SyncshellPanelPopup");
  assert.match(panel, /implicitHeight: folders \? folderPage\.implicitHeight : devicePage\.implicitHeight/);
  assert.doesNotMatch(panel.slice(panel.indexOf("id: tabPages"), panel.indexOf("BodyMore {")), /fillHeight/);
  assert.match(panel, /"share" : "folder_copy"/);
});

test("rescan and refresh show their work through the shared service", () => {
  const footer = ui("FooterActions");
  assert.match(footer, /busy: root\.controller\.service\.rescanAllShown\s+warnsBusy: true/);
  assert.match(footer, /busy: root\.controller\.service\.refreshShown\s+warnsBusy: true/);
  assert.match(footer, /onClicked: root\.controller\.service\.refreshByHand\(\)/);
  assert.match(ui("SharedWidgetTextButton"), /disabledOnColour: busy && warnsBusy \? Model\.WARNING/);
});

test("the hover texts are Omarchy's", () => {
  const theirs = ["BodyTabFolders", "BodyTabDevices", "BodyTabFoldersSelector", "BodyTabFoldersViewOptions", "BodyTabFoldersAddForm", "FooterActions",
    "BodyTabFoldersCard", "BodyTabDevicesCard", "BodyMore"].map(name => read(`omarchy/ui/${name}.qml`)).join("\n").replace(/" \+ "/g, "")
    // Only Omarchy starts the TUI and the GUI and dropped the refresh button so far.
    + '"To be added soon."'
    + '"Request latest Syncthing state.\\nActive folders with current errors\\nrescanned and errors rechecked."';
  const ours = ["SyncshellPanelPopup", "BodyTabFoldersViewOptions", "BodyTabFoldersAddForm", "FooterActions", "BodyTabFoldersCard", "BodyTabDevicesCard", "BodyMore"];
  for (const name of ours)
    for (const [, line] of ui(name).matchAll(/^\s+(?:help|titleHelp|idHelp): (.+)$/gm))
      for (const [text] of line.replace(/=== "\w+"/g, "").matchAll(/"[^"]+"/g)) assert.ok(theirs.includes(text), `${name}: ${text}`);
  assert.match(ui("Header"), /=== true \? "Stop syncing" : "Start syncing"/);
});

test("a state explains itself above its dot, and the row keeps its highlight there", () => {
  const list = ui("SharedWidgetDropdown"), dot = list.slice(list.indexOf("id: statusTarget"));
  assert.match(dot, /width: 15\s+height: 15\s+SharedWidgetToolTip {\s+visible: statusTarget\.hovered/);
  assert.match(list, /visible: rowHover\.hovered && !!text && !row\.modelData\.status/);
  // A handler inside the square would take the hover from the row's click area.
  assert.match(dot, /readonly property bool hovered: rowHover\.hovered && contains\(/);
  assert.equal(list.match(/HoverHandler {\s+id: rowHover/g).length, 1);
  assert.doesNotMatch(dot, /HoverHandler/);
});

test("every question has the words of all hosts, and its button names the action", () => {
  const id = "AAAAAAA-BBBBBBB-CCCCCCC", ask = (action, about) => {
    const q = model.question(action, about || {});
    return [q.title, q.detail, q.confirm, q.cancel];
  };
  assert.deepEqual(ask("folder.dismiss-pending", { name: "Docs", by: "phone" }), ["Reject folder request for <b>Docs</b> (by phone)?",
    "The folder is not added, and this device will not offer it again.", "Reject request", "Keep request"]);
  assert.deepEqual(ask("device.dismiss-pending", { name: "", id }), ["Dismiss pending request from <b>AAAAAAA</b>?",
    "It can reappear if the device connects again.", "Dismiss request", "Keep request"]);
  assert.deepEqual(ask("device.remove", { name: "phone", id }), ["Remove <b>phone</b> from this device?",
    "Folder sharing with it will be removed locally. Local folders and files remain.\nThe other device is unchanged.", "Remove device", "Cancel"]);
  assert.deepEqual(ask("folder.pause", { name: "Docs", id: "a-b" }), ["Unlink the folder <b>Docs</b>?",
    "Syncthing will pause synchronization. Its configuration and local files remain.\nFolder ID: a-b", "Unlink", "Cancel"]);
  assert.deepEqual(ask("folder.resume", { name: "Docs", id: "a-b" }), ["Link the folder <b>Docs</b>?",
    "Syncthing will resume synchronization for this folder.\nFolder ID: a-b", "Link", "Cancel"]);
  const forget = marker => ["Forget the folder <b>Docs</b>?", "This removes only its Syncthing configuration. The directory and data files will not be deleted. "
    + marker + "Rejoining the same remote folder requires this exact Folder ID: a-b", "Forget", "Cancel"];
  assert.deepEqual(ask("folder.forget", { name: "Docs", id: "a-b", marker: ".other" }), forget(""));
  assert.deepEqual(ask("folder.forget", { name: "Docs", id: "a-b", marker: ".stfolder" }),
    forget("Syncthing will also attempt to remove its internal .stfolder marker. "));
  assert.deepEqual(ask("folder.set-sharing", { name: "Docs", by: "phone", id: "a-b", label: "My docs" }), ["Share the folder <b>Docs</b> with phone?",
    "Folder ID a-b already exists here under folder label My docs.", "Share", "Cancel"]);
  assert.deepEqual(ask("folder.add-existing", { path: "/x/y" }), ["Create directory?", "Create /x/y and add the folder?", "Create and add", "Cancel"]);
  assert.deepEqual(ask("lifecycle.enable"), ["Enable autostart?", "Syncthing starts when you log in.", "Enable", "Cancel"]);
  assert.deepEqual(ask("lifecycle.disable"), ["Disable autostart?", "Syncthing no longer starts when you log in.", "Disable", "Cancel"]);
  assert.deepEqual(ask("webui.remove-profile"), ["Restore the default Web UI?", "Syncthing returns to its default Web UI and the Web UI themes Syncshell added are removed. Folders and files stay as they are.",
    "Restore", "Cancel"]);
  // A name cannot add markup.
  assert.equal(ask("folder.pause", { name: "x & <i>y</i>", id: "a" })[0], "Unlink the folder <b>x &amp; &lt;i&gt;y&lt;/i&gt;</b>?");
});

test("questions have two equal answers without red, in an order set in one place", () => {
  const dialog = ui("SharedDialogConfirm");
  assert.match(dialog, /layoutDirection: root\.actionLeft \? Qt\.LeftToRight : Qt\.RightToLeft/);
  assert.match(dialog, /property bool actionLeft: false/);
  assert.equal(dialog.match(/Layout\.preferredWidth: answers\.answerWidth\s+fitCaption: true/g).length, 2);
  assert.match(dialog, /primary: true/);
  assert.match(dialog, /onOpened: cancel\.forceActiveFocus\(\)/);
  assert.doesNotMatch(dialog, /destructive|inactiveColour/);
});

test("the card keeps Omarchy's gap between the head and the details", () => {
  assert.match(ui("SharedWidgetCard"), /anchors\.margins: Tokens\.padding\.large\s+\/\/[^\n]*\s+spacing: Math\.round\(Tokens\.spacing\.small \* 0\.75\)/);
});

test("a question starts without the error of an earlier action", () => {
  const source = read("caelestia/controllers/PanelController.qml").match(/\n    function requestConfirmation\([^]*?\n    }\n/)[0];
  const context = vm.createContext({ busy: false, view: { confirmation: null }, error: "old", service: { actionError: "old" },
    Model: { question: model.question, clone: value => ({ ...value }) }, restoreFocus() {}, update(change) { Object.assign(context.view, change); } });
  vm.runInContext(source + `requestConfirmation("folder.pause", { folderId: "a" }, { name: "A", id: "a" })`, context);
  assert.equal(context.view.confirmation.title, "Unlink the folder <b>A</b>?");
  assert.deepEqual([context.error, context.service.actionError], ["", ""]);
});

test("the open tab page lies above the other one, which still catches the pointer", () => {
  const panel = read("caelestia/ui/SyncshellPanelPopup.qml");
  assert.match(panel, /id: folderPage\n\s+z: tabPages\.folders \? 1 : 0/);
  assert.match(panel, /id: devicePage\n\s+z: tabPages\.folders \? 0 : 1/);
});
