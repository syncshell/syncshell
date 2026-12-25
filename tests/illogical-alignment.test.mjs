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
  for (const state of ["SYNCED", "LINKED", "SYNCING", "SCANNING", "SCAN+SYNC", "UNLINKED", "UNKNOWN", "ERROR"])
    assert.equal(model.folderStateHelp(state), omarchy.folderStateHelpText(state));
  for (const state of ["CONNECTED", "PAUSED", "DISCONNECTED"])
    assert.ok(read("omarchy/ui/BodyTabDevices.qml").includes(`return "${model.deviceStateHelp(state)}"`), state);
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

test("rescan and refresh show their work through the shared service", () => {
  const footer = ui("FooterActions");
  assert.match(footer, /busyTone: "warning"\s+busy: root\.service\.rescanAllShown/);
  assert.match(footer, /busyTone: "warning"\s+busy: root\.service\.refreshShown/);
  assert.match(footer, /onClicked: root\.service\.refreshByHand\(\)/);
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
  // Low rows drop their padding, so the panel actions name their height.
  assert.equal(ui("FooterActions").match(/Layout\.preferredHeight: root\.style\.smallControlHeight/g).length, 2);
});

test("a state explains itself above its dot, not anywhere in the row", () => {
  for (const [family, tip] of [["ii", "PopupToolTip"], ["waffle", "WPopupToolTip"]]) {
    const row = ui(`${family}/NativeChoice`);
    assert.match(row, new RegExp(`width: 15\\s+height: 15\\s+HoverHandler {\\s+id: dotHover[^]*\\s${tip} {[^]*?extraVisibleCondition: dotHover\\.hovered`));
    assert.match(row, /visible: root\.hovered && text !== "" && !root\.dot/);
  }
});
