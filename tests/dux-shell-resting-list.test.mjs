// A Dux list that opens or scrolls under a resting pointer keeps its own row;
// only a pointer that moves selects.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import vm from "node:vm";

const source = readFileSync(new URL("../hosts/dux-shell/ui/SharedWidgetDropdown.qml", import.meta.url), "utf8");

test("only a moving pointer selects a row", () => {
  const context = vm.createContext({ pointer: null, list: { currentIndex: 0 } });
  vm.runInContext(source.match(/\n    function pointed\([^]*?\n    }\n/)[0], context);
  const at = (x, y, index) => { context.pointed({ x, y }, index); return context.list.currentIndex; };
  assert.equal(at(50, 90, 2), 0, "the list opened under it");
  assert.equal(at(50, 90, 3), 0, "the list scrolled below it");
  assert.equal(at(51, 90, 3), 0, "a tremble");
  assert.equal(at(54, 92, 3), 3, "a movement");
  context.list.currentIndex = 1;
  assert.equal(at(54, 92, 2), 1, "the keyboard went on");
});

test("the row hands over the place in the list, and opening forgets the last one", () => {
  assert.match(source, /onPositionChanged: mouse => root\.pointed\(mapToItem\(list, mouse\.x, mouse\.y\), option\.index\)/);
  assert.match(source, /setSearch\(""\);\n        pointer = null;\n        opened = true;/);
});
