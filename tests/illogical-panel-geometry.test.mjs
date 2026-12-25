import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import vm from "node:vm";

const model = vm.createContext({});
vm.runInContext(readFileSync(new URL(
  "../hosts/illogical-impulse/models/PanelModel.js", import.meta.url), "utf8")
  .replace(/^\.pragma library\n/, ""), model);

const gap = 8, padding = 8;
// IllogicalPanel passes twice the transparent room each window keeps around its card.
const overlap = 12;
const main = { width: 400, height: 600 };
const side = (width, height) => ({ width, height, offset: 0, visible: true });
const bar = { x: 1800, y: 0, width: 40, height: 40 };

test("the side card touches the main pane on its right", () => {
  const g = model.geometry(1920, 1080, { x: 100, y: 0, width: 40, height: 40 }, main, side(360, 400), "top", gap, padding, overlap);
  assert.equal(g.stacked, false);
  assert.equal(g.side.x, g.main.x + g.main.width - overlap);
});

test("without room on the right the side card touches the main pane on its left", () => {
  const g = model.geometry(1920, 1080, bar, main, side(360, 400), "top", gap, padding, overlap);
  assert.equal(g.stacked, false);
  assert.equal(g.side.x + g.side.width - overlap, g.main.x);
});

test("stacked panes touch, below a top bar and above a bottom bar", () => {
  const narrow = { x: 0, y: 0, width: 40, height: 40 };
  const top = model.geometry(500, 1080, narrow, main, side(360, 400), "top", gap, padding, overlap);
  assert.equal(top.stacked, true);
  assert.equal(top.side.y, top.main.y + top.main.height - overlap);
  assert.ok(top.side.y + top.side.height <= 1080 - padding);
  const bottom = model.geometry(500, 1080, { x: 0, y: 1040, width: 40, height: 40 }, main, side(360, 400), "bottom", gap, padding, overlap);
  assert.equal(bottom.stacked, true);
  assert.equal(bottom.side.y + bottom.side.height - overlap, bottom.main.y);
  assert.ok(bottom.side.y >= padding);
});

test("without an overlap the windows themselves touch", () => {
  const g = model.geometry(1920, 1080, { x: 100, y: 0, width: 40, height: 40 }, main, side(360, 400), "top", gap, padding);
  assert.equal(g.side.x, g.main.x + g.main.width);
});

test("the bar gap stays", () => {
  const g = model.geometry(1920, 1080, { x: 100, y: 0, width: 40, height: 40 }, main, side(360, 400), "top", gap, padding, overlap);
  assert.equal(g.main.y, 40 + gap);
});

const source = file => readFileSync(new URL(`../hosts/illogical-impulse/${file}`, import.meta.url), "utf8");

test("the panel keeps the shell's own distance from the bar on every edge", () => {
  // The bar is 40 thick; its icons are smaller and sit inside.
  const inset = 6, own = 10, item = { x: 1200, y: 4, width: 32, height: 32 };
  const gaps = {
    top: g => g.y + inset - 40, bottom: g => 1080 - 40 - (g.y + g.height - inset),
    left: g => g.x + inset - 40, right: g => 1920 - 40 - (g.x + g.width - inset),
  };
  for (const [edge, gapOf] of Object.entries(gaps)) {
    const anchor = model.anchorOnBar(edge, item, 40, 1920, 1080);
    const g = model.geometry(1920, 1080, anchor, main, side(360, 400), edge, own - inset, 12, inset * 2);
    assert.equal(gapOf(g.main), own, edge);
    // Below or above its icon, right edges in line.
    if (edge === "top" || edge === "bottom") assert.equal(g.main.x + g.main.width, item.x + item.width, edge);
  }
});

test("the bar is counted once: the compositor adds nothing to the panel's place", () => {
  const panel = source("IllogicalPanel.qml");
  assert.equal(panel.split("PanelWindow {").length - 1, 2);
  assert.equal(panel.split("exclusionMode: ExclusionMode.Ignore").length - 1, 2);
  assert.match(panel, /host\.edge, style\.barGap - root\.cardInset, /);
  assert.match(source("ui/ii/NativeStyle.qml"), /barGap: Appearance\.sizes\.elevationMargin/);
  assert.match(source("ui/waffle/NativeStyle.qml"), /barGap: 12/);
});
