import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import vm from "node:vm";
const source = readFileSync(new URL("../hosts/dux-shell/ui/SyncshellPanelPopup.qml", import.meta.url), "utf8");
const handler = source.match(/^    function handleKey\(event\) \{[^]*?^    \}/m)[0] + "\nhandleKey";
const Qt = Object.fromEntries(["Escape", "Up", "Down", "Left", "Right", "R", "W", "T", "G", "P", "S", "Q"].map(k => ["Key_" + k, k]));
test("t and g start the programs, also while something runs", () => {
  const started = [], controller = { busy: true, view: {}, form: "", confirmation: null, keyboardNeeded: false, startApp: name => started.push(name) };
  const context = vm.createContext({ Qt, controller, root: { Window: { window: { activeFocusItem: null } } }, hasForm: false });
  const press = (key, event = {}) => {
    started.length = 0;
    vm.runInContext(handler, context)({ key, accepted: false, ...event });
    return [...started];
  };
  assert.deepEqual([press("T"), press("G")], [["tui"], ["gui"]]);
  assert.deepEqual(press("T", { isAutoRepeat: true }), []);
  controller.keyboardNeeded = true;
  assert.deepEqual(press("G"), []);
});

test("p requests the service toggle on either tab, even with no selection", () => {
  for (const tab of ["folders", "devices"]) {
    for (const selected of [null, { id: "retained", paused: false }]) {
      let toggles = 0;
      const controller = { tab, view: { tab }, folder: selected, device: selected,
        requestServiceToggle() { toggles++; } };
      const root = { Window: { window: { activeFocusItem: null } } };
      const context = vm.createContext({ Qt, controller, root, hasForm: false });
      const run = vm.runInContext(handler, context);
      const event = { key: "P", accepted: false };
      run(event);
      assert.equal(toggles, 1);
      assert.equal(event.accepted, true);
      // A folder action does not stop p: the controller queues it.
      controller.busy = true;
      toggles = 0;
      run({ key: "P", accepted: false });
      assert.equal(toggles, 1);
      controller.busy = false;
      // A form, a question or the choice of the service's state is open.
      for (const guard of ["repeat", "keyboardNeeded", "editor"]) {
        toggles = 0;
        controller.keyboardNeeded = guard === "keyboardNeeded";
        root.Window.window.activeFocusItem = guard === "editor" ? { cursorPosition: 1 } : null;
        run({ key: "P", isAutoRepeat: guard === "repeat", accepted: false });
        assert.equal(toggles, 0, guard);
      }
    }
  }
});

test("keys that still reach the panel go to the open list", () => {
  const list = readFileSync(new URL("../hosts/dux-shell/ui/SharedWidgetDropdown.qml", import.meta.url), "utf8");
  const trigger = list.slice(list.indexOf("id: trigger\n"), list.indexOf("StyledRect {"));
  const body = trigger.match(/Keys\.onPressed: event => \{([^]*?)\n        \}/)[1];
  const handled = [], opened = [];
  const context = vm.createContext({ Qt, root: { opened: true, enabled: true,
    handleKey: (event, editing) => handled.push([event.key, editing]), open: () => opened.push(1) } });
  const press = vm.runInContext(`(event => {${body}\n})`, context);
  const event = { key: "P", accepted: false };
  press(event);
  assert.equal(event.accepted, true, "p would stop Syncthing");
  assert.deepEqual(handled, [["P", false]]);
  context.root.opened = false;
  const outside = { key: "P", accepted: false };
  press(outside);
  assert.equal(outside.accepted, false);
  assert.match(list, /opened = true;[^]*?trigger\.forceActiveFocus\(\);\n\s+Qt\.callLater/);
});

test("return in a list's search chooses once", () => {
  const list = readFileSync(new URL("../hosts/dux-shell/ui/SharedWidgetDropdown.qml", import.meta.url), "utf8");
  const search = list.slice(list.indexOf("id: search\n"), list.indexOf("id: list\n"));
  assert.match(search, /Keys\.onPressed: event => root\.handleKey\(event, true\)/);
  assert.doesNotMatch(search, /onAccepted/);
});
