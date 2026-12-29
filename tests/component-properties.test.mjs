// A property that a component does not have, or that is readonly, keeps the
// whole panel from loading, and only the shell itself would say so.
import assert from "node:assert/strict";
import { globSync, readFileSync } from "node:fs";
import { basename } from "node:path";
import { fileURLToPath } from "node:url";
import test from "node:test";

const root = fileURLToPath(new URL("..", import.meta.url));
// Item's own, and what a parent attaches.
const everyItem = new Set(`id objectName x y z width height implicitWidth implicitHeight visible enabled opacity clip focus activeFocusOnTab
  anchors parent data children states transitions scale rotation transform layer`.split(/\s+/));
// Of the shells' own parts below ours, as far as we set them from outside.
const foreign = {
  Text: "text elide wrapMode horizontalAlignment", StyledText: "text elide wrapMode horizontalAlignment", Popup: "contentItem", "Controls.ToolTip": "text",
  DTextField: "text placeholderText",
  IconButton: "icon disabled checked isToggle",
  "QQC.ToolTip": "text",
  StyledTextField: "text readOnly topPadding bottomPadding",
  IconTextButton: "icon font spacing checked isToggle focusPolicy inactiveOnColour horizontalPadding verticalPadding",
  "Ui.Button": "text iconText iconSize fontFamily fontSize foreground bordered focusable hasCursor leftAlign horizontalPadding verticalPadding",
};
const strip = source => source.replace(/\/\*[^]*?\*\//g, "").replace(/(^|[^:"'])\/\/.*$/gm, "$1");

// The names set directly in a block that starts after its opening brace.
function assigned(source, start) {
  const names = [];
  let depth = 0, line = "";
  for (let at = start; at < source.length && depth >= 0; at++) {
    const char = source[at];
    if (char === '"' || char === "'" || char === "`") {
      for (at++; at < source.length && source[at] !== char; at++) if (source[at] === "\\") at++;
      line += "_";
      continue;
    }
    if ("{([".includes(char)) {
      if (depth === 0 && char === "{") line = line.replace(/^\s*[A-Z][\w.]*\s*$/, "");
      depth++;
    } else if ("})]".includes(char)) depth--;
    else if (depth === 0 && (char === "\n" || char === ";")) line = "";
    else if (depth === 0) {
      line += char;
      const [, name] = line.match(/^\s*([a-z]\w*)(?:\.\w+)*\s*:$/) ?? [];
      if (name) names.push(name);
    }
  }
  return names;
}

for (const host of ["caelestia", "dux-shell", "illogical-impulse", "omarchy"]) test(`${host}: components only get properties they have`, () => {
  const files = Object.fromEntries(globSync(`hosts/${host}/ui/*.qml`, { cwd: root }).map(path => [basename(path, ".qml"), strip(readFileSync(root + path, "utf8"))]));
  const known = {};
  const chain = name => known[name] ??= (() => {
    const source = files[name], [, base] = source.match(/^([A-Z][\w.]*) \{/m);
    const own = [...source.matchAll(/^    (required |readonly |default )*property (?:alias |list<\w+> |[\w.<>]+ )(\w+)/gm)];
    const parent = files[base] ? chain(base) : { all: new Set([...everyItem, ...(foreign[base] ?? "").split(" ")]), fixed: new Set() };
    return { all: new Set([...parent.all, ...own.map(([, , property]) => property), ...assigned(source, source.search(/^[A-Z][\w.]* \{/m) + base.length + 2),
      ...[...source.matchAll(/^    signal (\w+)/gm)].map(([, signal]) => signal)]),
      fixed: new Set([...parent.fixed, ...own.filter(([line]) => line.includes("readonly ")).map(([, , property]) => property)]) };
  })();
  const wrong = [];
  let seen = 0;
  for (const [file, source] of Object.entries(files))
    for (const use of source.matchAll(/^(\s+)(?:\w+: )?([A-Z]\w+) \{/gm)) {
      if (!files[use[2]]) continue;
      seen++;
      const { all, fixed } = chain(use[2]);
      for (const name of assigned(source, use.index + use[0].length))
        if (fixed.has(name) || !all.has(name) && !/^on[A-Z]/.test(name)) wrong.push(`${file}: ${use[2]}.${name}`);
    }
  assert.ok(seen > 30, `${seen} uses`);
  assert.deepEqual([...new Set(wrong)], []);
});
