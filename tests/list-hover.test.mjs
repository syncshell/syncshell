// A list can open right under a resting pointer. Hovering a row must not select
// it then, or Return takes a folder or device that nobody chose. Omarchy's own
// PointerMoveGate tells a moving pointer; the other hosts select by click only,
// so that we own no mouse rules there.
import assert from "node:assert/strict";
import { globSync, readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import test from "node:test";

const base = fileURLToPath(new URL("../hosts/", import.meta.url));
const read = file => readFileSync(base + file, "utf8");

test("outside Omarchy hovering selects nothing in a list", () => {
  const files = globSync("{dux-shell,caelestia,illogical-impulse,noctalia}/ui/**/*.{qml,luau}", { cwd: base });
  assert.ok(files.length > 100, `${files.length} files`);
  for (const file of files) {
    const code = read(file);
    assert.doesNotMatch(code, /on(PositionChanged|Entered)[^\n]*(\n[^\n]*){0,2}(currentIndex|[sS]elected\w*|[cC]ursor)\s*=(?!=)/, file);
    assert.doesNotMatch(code, /onHover[^\n]*(\n[^\n]*){0,2}[cC]ursor\s*(=|,)(?!=)/, file);
  }
});

test("on Omarchy every row asks whether the pointer moved", () => {
  for (const file of ["SharedWidgetDropdown", "SharedWidgetMultiSelect", "SharedDialogConfirm", "SharedDialogChoice", "SettingsSelfRemovalDialog", "SettingsMenu"])
    assert.match(read(`omarchy/ui/${file}.qml`), /onPositionChanged: function \(mouse\) {\s+if \(pointerGate\.moved\(this, mouse\)\)/, file);
});
