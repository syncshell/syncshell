// The points Ilya checked by hand on Dux, held on Illogical Impulse in both of
// its families: lists, hover texts and the footer's feedback follow Omarchy.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import vm from "node:vm";

const read = path => readFileSync(new URL(`../hosts/${path}`, import.meta.url), "utf8");
const ui = name => read(`illogical-impulse/ui/${name}.qml`), families = ["ii", "waffle"];
const load = path => {
  const context = vm.createContext({});
  vm.runInContext(read(path).replace(/^\.\w.*$/gm, ""), context);
  return context;
};
const model = load("illogical-impulse/models/PanelModel.js"), omarchy = load("omarchy/models/PanelModel.js");

test("rows carry Omarchy's words and the state's role", () => {
  for (const state of ["SYNCED", "LINKED", "SYNCING", "SCANNING", "SCAN+SYNC", "UNLINKED", "UNKNOWN", "ERROR", "OUT OF SYNC", "WAITING"])
    assert.equal(model.folderStateHelp(state), omarchy.folderStateHelpText(state));
  for (const state of ["CONNECTED", "PAUSED", "DISCONNECTED"])
    assert.ok(read("omarchy/models/PanelModel.js").includes(`return "${model.deviceStateHelp(state)}"`), state);
  const folder = { id: "a", label: "A", path: "/a", status: { state: "idle" } };
  const [row] = model.folderOptions([folder], true, null, "name", "");
  assert.deepEqual([row.status, row.role, row.help], ["SYNCED", "success", "SYNCED · Up to date"]);
  // The card's own state wins, so list and card never disagree.
  assert.equal(model.folderOptions([folder], true, null, "name", "", () => "SCANNING")[0].status, "SCANNING");
});

test("a list has one search row, one line per entry and a visible frame", () => {
  const list = ui("SharedWidgetDropdown");
  assert.match(list, /"To search press '\/'"/);
  assert.doesNotMatch(list, /results"|"detail"/);
  assert.match(list, /visible: root\.filtered\.length < root\.totalCount/);
  assert.match(list, /background: Loader { sourceComponent: root\.style\.menuSurface }/);
  assert.match(ui("BodyTabFoldersSelector"), /SharedWidgetIconButton {[^}]*?actionIcon: "filter"[^}]*?help: "Filter and sort folders"/);
  for (const family of families) {
    assert.match(ui(`${family}/NativeStyle`), /menuSurface: NativeMenuSurface {}/);
    assert.match(ui(`${family}/NativeChoice`), /visible: root\.dot\s+implicitWidth: 7\s+implicitHeight: 7/);
    assert.match(ui(`${family}/NativeIconButton`), /filter: "/);
    assert.doesNotMatch(ui(`${family}/NativeIconButton`), /folder_shared|people-team|image-copy/);
  }
  assert.match(ui("ii/NativeMenuSurface"), /border\.color: Appearance\.colors\.colOutline/);
});

test("the list has the keys, / searches and Escape leaves the search first", () => {
  const body = ui("SharedWidgetDropdown").match(/^    function handleKey\([^]*?^    }/m)[0];
  const press = (state, event) => {
    const did = [], Qt = { Key_Escape: 1, Key_Right: 2, Key_Down: 3, Key_Up: 4, Key_Return: 5, Key_Enter: 6, Key_Space: 7, Key_Slash: 8, Key_Q: 9, Key_J: 10, Key_K: 11, Key_L: 12, Key_Left: 13, Key_H: 14 };
    const context = vm.createContext({ Qt, selectorKey: "folder", searchable: true, optionsContent: {}, filtered: [{ id: "a" }], ...state,
      controller: { selector: "folder", viewOptionsOpen: !!state.filters, queries: { folder: state.query || "" }, closeSelector: () => did.push("close") },
      search: { item: { activeFocus: !!event.editing }, focusControl: () => did.push("search") }, list: { item: { currentIndex: 0 } },
      setQuery: value => did.push(`query ${value}`), focusList: () => did.push("list"), select: id => did.push(`select ${id}`), enabledIndex: () => 0, viewOptions: {}, root: {} });
    vm.runInContext(`${body}\nhandleKey(${JSON.stringify({ key: 0, ...event })})`, context);
    return [...did, context.controller.viewOptionsOpen ? "filters" : ""].join();
  };
  assert.equal(press({}, { key: 8 }), "search,");
  assert.equal(press({ searchable: false }, { key: 8 }), "");
  assert.equal(press({ query: "x" }, { key: 1, editing: true }), "query ,list,");
  assert.equal(press({ query: "x" }, { key: 1 }), "query ,list,");
  assert.equal(press({}, { key: 1 }), "close,");
  assert.equal(press({ filters: true }, { key: 1 }), "");
  assert.equal(press({}, { key: 12 }), "filters");
  assert.equal(press({}, { key: 5 }), "select a,");
  assert.equal(press({ query: "x" }, { key: 9, editing: true }), "");
});

test("the view options lie over the list, with checkboxes and radio buttons", () => {
  const options = ui("BodyTabFoldersViewOptions"), list = ui("SharedWidgetDropdown");
  assert.match(options, /\? "checked" : root\.controller\.groups\.length > 0 \? "mixed" : "empty"/);
  assert.match(options, /"radio-checked" : "radio"/);
  assert.match(options, /Layout\.alignment: Qt\.AlignRight[^]*?text: "Reset defaults"/);
  for (const family of families) assert.match(ui(`${family}/NativeSelectionMark`), /radio-checked/);
  // A press beside them closes only them: the list covers the panel meanwhile.
  assert.match(list, /var covers = filters\.visible;/);
  assert.match(list, /if \(root\.searchNext\) search\.focusControl\(\);\s+else root\.focusList\(\);/);
});

test("icon buttons are squares as high as the list beside them", () => {
  assert.match(ui("SharedWidgetIconButton"), /implicitWidth: square \? style\.controlHeight[^\n]*\n\s+implicitHeight: square \? style\.controlHeight/);
  assert.match(ui("SharedWidgetDropdown"), /implicitHeight: style\.controlHeight/);
});

test("rescan shows its work through the shared service", () => {
  const footer = ui("FooterActions");
  assert.match(footer, /busyTone: "warning"\s+busy: root\.service\.rescanAllShown/);
  assert.doesNotMatch(read("illogical-impulse/IllogicalService.qml"), /refreshStatus/);
});

test("the hover texts are Omarchy's", () => {
  const theirs = ["BodyTabFolders", "BodyTabDevices", "BodyTabFoldersSelector", "BodyTabFoldersViewOptions", "BodyTabFoldersAddForm", "FooterActions",
    "BodyTabFoldersCard", "BodyTabDevicesCard", "BodyMore"].map(name => read(`omarchy/ui/${name}.qml`)).join("\n").replace(/" \+ "/g, "");
  for (const name of ["BodyTabFolders", "BodyTabDevices", "BodyTabFoldersSelector", "BodyTabFoldersViewOptions", "BodyTabFoldersAddForm", "FooterActions", "BodyTabDevicesCard", "BodyMore"])
    for (const [, line] of ui(name).matchAll(/\b(?:help|titleHelp|actionHelp|idHelp): (?!\(|status)([^,;}\n]+)/g))
      for (const [text] of line.matchAll(/"[^"]+"/g)) assert.ok(theirs.includes(text), `${name}: ${text}`);
  assert.match(ui("Header"), /=== true \? "Stop syncing" : "Start syncing"/);
});

test("a list's field looks like one: a surface, an arrow and who sent an invitation", () => {
  assert.match(ui("SharedWidgetDropdown"), /field: true\s+detail: root\.detail/);
  assert.match(ui("BodyPendingRequests"), /detail: root\.folders && root\.controller\.selectedOffer \? root\.controller\.selectedOffer\.trailing/);
  assert.match(model.offerOptions([{ folderId: "a", deviceId: "D" }], () => "Phone")[0].trailing, /^\(by Phone\)$/);
  assert.match(ui("ii/NativeSelect"), /colBackground: Appearance\.colors\.colSecondaryContainer[^]*keyboard_arrow_down/);
  assert.match(ui("waffle/NativeSelect"), /border\.width: 1[^]*"chevron-up" : "chevron-down"/);
  for (const family of families) assert.match(ui(`${family}/NativeField`), /border\.width: /);
});

test("the rates on the device card have a width of their own", () => {
  // An eliding text without one asks for none and stays empty.
  assert.match(ui("SharedWidgetDetailLine"), /elide: fill \? Text\.ElideRight : Text\.ElideNone/);
  assert.equal(ui("BodyTabDevicesCard").match(/fill: false/g).length, 2);
});

test("cards name their kind and the header's words stand on one line", () => {
  assert.match(ui("BodyTabFoldersCard"), /icon: "folder"/);
  assert.match(ui("BodyTabDevicesCard"), /icon: "computer"/);
  for (const family of families) assert.match(ui(`${family}/NativeButton`), /name: root\.leadingSymbol/);
  assert.equal(ui("SharedWidgetInfoPair").match(/Layout\.alignment: Qt\.AlignBaseline/g).length, 2);
  // Low rows drop their padding, so the footer's buttons name their height.
  assert.match(ui("FooterActions"), /component RowButton: SharedWidgetTextButton {\s+Layout\.preferredHeight: root\.style\.smallControlHeight\s+compact: true/);
});

test("a state explains itself above its dot, not anywhere in the row", () => {
  for (const [family, tip] of [["ii", "PopupToolTip"], ["waffle", "WPopupToolTip"]]) {
    const row = ui(`${family}/NativeChoice`);
    assert.match(row, new RegExp(`width: 15\\s+height: 15\\s+HoverHandler {\\s+id: dotHover[^]*\\s${tip} {[^]*?extraVisibleCondition: dotHover\\.hovered`));
    assert.match(row, /visible: root\.hovered && text !== "" && !root\.dot/);
  }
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
  assert.match(dialog, /uniformCellSizes: true\s+layoutDirection: root\.style\.actionLeft \? Qt\.LeftToRight : Qt\.RightToLeft/);
  // Each family as in its own dialogs.
  assert.match(ui("ii/NativeStyle"), /property bool actionLeft: false/);
  assert.match(ui("waffle/NativeStyle"), /property bool actionLeft: true/);
  assert.match(dialog, /fill: "accent"[^]*fill: "tonal"/);
  assert.match(dialog, /Qt\.callLater\(cancel\.focusControl\)/);
  // Enter gives the preselected answer, whatever the desktop theme says.
  for (const family of families) assert.match(ui(`${family}/NativeButton`), /Qt\.Key_Enter\) {[^}]*?root\.click\(\);/);
  assert.doesNotMatch(dialog, /danger|destructive/);
});

test("Escape cancels a question instead of hiding it", () => {
  const controller = read("illogical-impulse/controllers/PanelController.qml");
  assert.match(controller, /readonly property bool confirmationVisible: confirmation !== null/);
  assert.match(controller, /else if \(confirmationVisible\) {\s+cancelConfirmation\(\);/);
});

test("a question names a folder as the list does", () => {
  const folders = [{ id: "a", path: "/x/docs", label: "A" }, { id: "b", path: "/y/docs" }, { id: "c", path: "/x/music" }];
  const rows = model.folderOptions(folders, true, null, "name", "");
  for (const folder of folders)
    assert.equal(model.listName(folder, folders), rows.find(row => row.id === folder.id).label);
});

test("the card keeps Omarchy's gap and its height in every state", () => {
  const card = ui("SharedWidgetCard"), folder = ui("BodyTabFoldersCard");
  assert.match(card, /spacing: 0\s+RowLayout {/);
  assert.match(card, /Layout\.topMargin: 6\s/);
  assert.match(card, /Layout\.minimumHeight: line\.implicitHeight \* root\.detailLines/);
  assert.match(folder, /objectName: "folder-errors"[^}]*Layout\.preferredHeight: meta\.implicitHeight/);
  const activity = ui("BodyTabFoldersCardActivity");
  assert.equal(activity.match(/size: "caption"/g).length, activity.match(/SharedWidgetNativeText {/g).length);
});

test("the add form starts with a new folder identity and finds the way back to it", () => {
  const form = ui("BodyTabFoldersAddForm"), first = "Create a new folder identity";
  assert.ok(read("omarchy/ui/BodyTabFoldersAddForm.qml").includes(`label: "${first}"`));
  assert.ok(form.includes(`: "${first}"\n`) && form.includes(`[{id: "", label: "${first}"}].concat(root.controller.offerRows)`));
  assert.match(form, /visible: root\.controller\.offerRows\.length > 0 \|\| root\.accepting/);
  const controller = read("illogical-impulse/controllers/PanelController.qml");
  const lift = name => controller.match(new RegExp(`\n    function ${name}\\([^]*?\n    }\n`))[0];
  for (const preparing of [false, true]) {
    let asked = 0;
    const offer = { folderId: "their-id", deviceId: "PEER", label: "Theirs" };
    const context = vm.createContext({ blocked: false, view: "add-folder", preparing, error: "", preparationError: "", draftGeneration: 4,
      suggestionGeneration: 4, idEdited: false, draft: { folderId: "mine", path: "/x", label: "", deviceIds: [], pendingDeviceId: "" },
      offerRows: [{ id: "k", offer }], Model: { byId: (rows, id) => rows.find(row => row.id === id) },
      FormModel: { folderDraft: o => ({ folderId: o?.folderId ?? "", path: "", label: o?.label ?? "", deviceIds: o ? [o.deviceId] : [], pendingDeviceId: o?.deviceId ?? "" }) },
      service: { requestFolderIdSuggestion: () => !!++asked } });
    vm.runInContext(["chooseFolderOffer", "leaveFolderOffer", "generateFolderId"].map(lift).join(""), context);
    // Choosing it again changes nothing that was typed.
    context.chooseFolderOffer("");
    assert.equal(context.draft.folderId, "mine");
    context.chooseFolderOffer("k");
    assert.equal(context.draft.folderId, "their-id");
    context.chooseFolderOffer("");
    assert.deepEqual({ ...context.draft, deviceIds: context.draft.deviceIds.length }, { folderId: "", path: "/x", label: "", deviceIds: 0, pendingDeviceId: "" });
    // The next suggestion fills the ID, a running one is not asked for twice.
    assert.equal(asked, preparing ? 0 : 1);
    assert.equal(context.suggestionGeneration, context.draftGeneration);
    assert.equal(context.idEdited, false);
  }
});

test("the bar icon's tooltip stands beside waffle's bar and a vertical ii bar", () => {
  const entry = read("illogical-impulse/IllogicalBarEntry.qml");
  const edge = entry.match(/property int tipEdge: ([^]*?)\n    implicitWidth/)[1];
  const Edges = { None: 0, Top: 1, Left: 2, Right: 4 };
  const side = (family, vertical, bottom, host = { family }) =>
    vm.runInNewContext(edge, { host, Edges, Config: { options: { bar: { vertical, bottom }, waffles: { bar: { bottom } } } } });
  assert.equal(side("ii", true, false), Edges.Right, "left bar");
  assert.equal(side("ii", true, true), Edges.Left, "right bar");
  for (const bottom of [false, true])
    assert.equal(side("ii", false, bottom), Edges.None, "ii's horizontal bar has room for its own");
  // Waffle has only a horizontal bar, whatever ii's settings say.
  for (const vertical of [false, true]) {
    assert.equal(side("waffle", vertical, false), Edges.Bottom, "bar at the top");
    assert.equal(side("waffle", vertical, true), Edges.Top, "bar at the bottom");
  }
  assert.equal(side("ii", true, false, null), Edges.None);
  assert.equal(entry.match(/PopupToolTip {[^}]*anchorEdges: root\.tipEdge/g).length, 2);
  // One of the two tooltips at a time.
  assert.match(entry, /help: root\.tipEdge === Edges\.None \? root\.tip : ""/);
  assert.match(entry, /active: root\.tipEdge !== Edges\.None\s+sourceComponent: root\.host && root\.host\.family === "waffle" \? waffleTip : narrowTip/);
});

test("a question stands without an older error, or the one it answers", () => {
  const controller = read("illogical-impulse/controllers/PanelController.qml"), old = "folder path does not exist";
  const lift = name => controller.match(new RegExp(`\n    function ${name}\\([^]*?\n    }\n`))[0];
  const start = submitted => {
    const context = vm.createContext({ error: "", view: "add-folder", draftGeneration: 1, confirmation: null, pending: false, submitted,
      service: { actionError: old, busy: false }, Model: { clone: value => ({ ...value }), question: model.question }, focusRequested() {} });
    vm.runInContext(lift("settled") + lift("requestConfirmation"), context);
    return context;
  };
  const fail = (code, createDirectory) => {
    const context = start({ action: "folder.add-existing", args: { path: "/x", createDirectory }, generation: 1 });
    context.settled("folder.add-existing", false, null, { code, message: old });
    return [context.confirmation && [context.confirmation.title, context.confirmation.args.createDirectory], context.error, context.service.actionError];
  };
  assert.deepEqual(fail("path_missing"), [["Create directory?", true], "", ""]);
  // Any other failure, or one after the question, still shows,
  for (const args of [["denied"], ["path_missing", true]])
    assert.deepEqual(fail(...args), [null, old, old]);
  // until something else is asked.
  const later = start(null);
  later.error = old;
  assert.equal(later.requestConfirmation("folder.pause", { folderId: "a" }, { name: "A", id: "a" }), true);
  assert.deepEqual([later.error, later.service.actionError], ["", ""]);
});

test("a form or question holds the keyboard, and opens after the panel", () => {
  const panel = read("illogical-impulse/IllogicalPanel.qml"), [main, side] = [panel.indexOf("id: main\n"), panel.indexOf("id: side\n")];
  // On demand the panel took it back; None there, or a switch, ended ii's grab.
  assert.match(panel.slice(main, side), /keyboardFocus: WlrKeyboardFocus\.OnDemand\n/);
  assert.match(panel.slice(side), /keyboardFocus: WlrKeyboardFocus\.Exclusive\n/);
  assert.equal(panel.match(/keyboardFocus:/g).length, 2);
  assert.match(panel, /function onFrameSwapped\(\) {\s+root\.mainShown = true;/);
  assert.match(panel.slice(side), /visible: root\.sideVisible && root\.mainShown\n/);
});

test("a cancelled question gives the keyboard back to the form under it", () => {
  const controller = read("illogical-impulse/controllers/PanelController.qml");
  const cancel = controller.match(/\n    function cancelConfirmation\([^]*?\n    }\n/)[0];
  for (const formVisible of [true, false]) {
    const seen = [], context = vm.createContext({ pending: false, confirmation: { args: {} }, formVisible,
      focusRequested: key => seen.push(key), restoreTrigger: () => seen.push("trigger") });
    vm.runInContext(cancel + "cancelConfirmation()", context);
    assert.deepEqual([context.confirmation, seen], [null, [formVisible ? "first-field" : "trigger"]]);
  }
});

test("Return presses every button, also the small ones", () => {
  for (const family of families) for (const name of ["NativeButton", "NativeIconButton"])
    assert.match(ui(`${family}/${name}`), /event\.key === Qt\.Key_Return \|\| event\.key === Qt\.Key_Enter\) {[^}]*root\.click\(\);/, `${family}/${name}`);
});

test("every symbol before a word is known to both families", () => {
  const used = new Set(["BodyMore", "FooterActions", "SharedWidgetIdCopyButton", "BodyTabFoldersCard", "BodyTabDevicesCard"]
    .flatMap(name => [...ui(name).matchAll(/leadingSymbol: (.+)/g)].flatMap(([, value]) => [...value.matchAll(/"(\w[\w-]*)"/g)].map(([, symbol]) => symbol))));
  assert.ok(used.has("refresh") && used.has("copy"), [...used].join());
  for (const symbol of used) assert.match(ui("ii/NativeSymbol"), new RegExp(`\\b"?${symbol}"?: "`), symbol);
  assert.match(ui("waffle/NativeSymbol"), /root\.name === "refresh" \? "arrow-sync"/);
});
