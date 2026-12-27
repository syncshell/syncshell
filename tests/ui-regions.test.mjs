// The same part of the panel is in the same file on every host, see "File
// names" in hosts/dux-shell/README.md. A file or marker that only some hosts
// have needs its reason here.
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import test from "node:test";

const hosts = ["omarchy", "dux-shell", "caelestia", "illogical-impulse", "noctalia"];
const folder = host => new URL(`../hosts/${host}/ui/`, import.meta.url);
// Illogical's ii/ and waffle/ hold the native parts of its two families.
const files = Object.fromEntries(hosts.map(host => [host, readdirSync(folder(host), { withFileTypes: true })
  .filter(entry => entry.isFile()).map(entry => entry.name)]));
const region = file => file.replace(/\.\w+$/, "");
const but = host => hosts.filter(other => other !== host);

// [files, the hosts that have them, why not the others]
const partial = [
  ["BodyTabFolders BodyTabDevices BodyTabFoldersSelector", but("caelestia"), "one toolbar and selector serve both tabs, in the popup"],
  ["BodyTabFoldersAddFormPicker", ["caelestia", "illogical-impulse", "noctalia"], "the others open a window of their own to pick a folder"],
  ["SyncshellPanelPopup", but("noctalia"), "the host draws the window, the entry file fills it"],
  ["SyncshellPanelMain", ["illogical-impulse"], "one frame shows the panel or the side card"],
  ["SettingsMenu", ["omarchy", "noctalia"], "a short menu inside the panel"],
  ["SettingsPage", but("omarchy"), "a page with fields"],
  ["SettingsPageServiceControls SettingsSelfRemovalSteps", ["noctalia"], "a page of the menu each"],
  ["SettingsSelfRemovalDialog", ["omarchy"], "the others are removed by their host or installer"],
  ["SharedWidgetMonoIcon", but("noctalia"), "the host cannot tint an image, the palette writes tinted files"],
  ["SharedWidgetStateChip", ["omarchy", "caelestia", "noctalia"], "part of the card itself elsewhere"],
  ["SharedWidgetToolTip", ["omarchy", "dux-shell", "caelestia"], "the others take the host's tooltip"],
  ["SharedWidgetHoverHelp SharedWidgetDisabledHelp", ["illogical-impulse"], "bring that tooltip to parts without one"],
  ["SharedWidgetTooltipButton SharedWidgetTooltipActionButton", ["omarchy"], "the shell's own buttons with our tooltip"],
  ["SharedWidgetHoverChoice", ["omarchy"], "only its keyboard cursor follows the pointer"],
  ["SharedWidgetChoice", ["dux-shell", "caelestia"], "the hosts have no small checkbox and radio button"],
  ["SharedWidgetCheckbox", ["noctalia"], "the host only has a switch"],
  ["SharedWidgetNativeField SharedWidgetNativeSymbol SharedWidgetNativeText", ["illogical-impulse"], "ii or Waffle, chosen at runtime"],
  ["SharedWidgetBusyIcon SharedWidgetLayout", ["noctalia"], "the host has no rotation, solid rule or long lists"],
  ["UiConstants", ["omarchy", "dux-shell", "noctalia"], "the others take their sizes from the host's style"],
];

// [text, the file it is in on every host, the exceptions]
const markers = [
  ['"Tracked"', "Header"],
  ["File syncing", "BodyTabFoldersCardActivity"],
  ['"Copy folder ID"', "BodyTabFoldersCard"],
  ['"Active first"', "BodyTabFoldersViewOptions"],
  ['"Create a new folder', "BodyTabFoldersAddForm"],
  ['"Add remote device"', "BodyTabDevicesAddForm"],
  ["Rescan all folders", "FooterActions"],
  // Omarchy's button takes part in the popup's keyboard rows.
  ['"Less', "BodyMore", { omarchy: "SyncshellPanelPopup" }],
];

test("every ui file is named after its part of the panel", () => {
  for (const host of hosts)
    for (const file of files[host])
      assert.match(file, /^(SyncshellPanel|Header|Body|Footer|Settings|SharedDialog|SharedWidget|UiConstants)\w*\.(qml|js|luau)$/, host);
});

test("a file that only some hosts have is listed with its reason", () => {
  const listed = Object.fromEntries(partial.flatMap(([names, on]) => names.split(" ").map(name => [name, on])));
  const found = {};
  for (const name of new Set(hosts.flatMap(host => files[host].map(region)))) {
    const on = hosts.filter(host => files[host].map(region).includes(name));
    if (on.length < hosts.length) found[name] = on;
  }
  assert.deepEqual(found, listed);
});

test("each part of the panel is in the same file on every host", () => {
  for (const [text, file, except = {}] of markers)
    for (const host of hosts) {
      const holders = files[host].filter(name =>
        readFileSync(new URL(name, folder(host)), "utf8").toLowerCase().includes(text.toLowerCase()));
      assert.deepEqual(holders.map(region), [except[host] ?? file], `${host}: ${text}`);
    }
});
