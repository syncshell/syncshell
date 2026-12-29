// The TUI and GUI buttons of the shells beside Omarchy: the same words and
// rules, with each shell's own terminal and settings.
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { chmodSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import test from "node:test";
import vm from "node:vm";

const read = path => readFileSync(new URL(`../${path}`, import.meta.url), "utf8");
const paths = vm.createContext({});
vm.runInContext(read("shared/Paths.js").replace(".pragma library", ""), paths);
const shared = read("shared/AppPrograms.qml");

test("a command opens in the shell's terminal, or in one that is there", () => {
  const folder = mkdtempSync(`${tmpdir()}/syncshell-terminal-`), terminal = name => {
    writeFileSync(`${folder}/${name}`, `#!/bin/sh\nprintf '%s|' ${name} "$@"\n`);
    chmodSync(`${folder}/${name}`, 0o755);
  };
  const run = own => {
    const [command, ...args] = paths.terminalCommand(own, ["sh", "-c", "two words", "sh", "/my app"]);
    return spawnSync(`/bin/${command}`, args, { encoding: "utf8", env: { PATH: folder } }).stdout;
  };
  try {
    terminal("kitty");
    assert.equal(run(["kitty", "-1", "-e"]), "kitty|-1|-e|sh|-c|two words|sh|/my app|");
    assert.equal(run([]), "kitty|-e|sh|-c|two words|sh|/my app|");
    assert.equal(run(["foot"]), "kitty|-e|sh|-c|two words|sh|/my app|", "foot is not installed");
    terminal("foot");
    assert.equal(run(["foot"]), "foot|sh|-c|two words|sh|/my app|");
  } finally {
    rmSync(folder, { recursive: true });
  }
});

test("the window names the package the GUI needs, and shows what nobody can remove", () => {
  const context = vm.createContext({ installWebView: "", dropPackages: "", missing: ["syncshell-gui", "syncshell-tui"], files: {} });
  context.programs = vm.runInContext(shared.match(/programs: (\({[^]*?\n        }\))/)[1], context);
  for (const name of ["defaultFound", "removal", "commandWindow"])
    vm.runInContext(shared.match(new RegExp(`\n    function ${name}\\([^]*?\n    }\n`))[0], context);
  const gui = context.commandWindow("gui"), tui = context.commandWindow("tui");
  assert.deepEqual([gui.title, gui.text, gui.copy, gui.button], ["Install GUI (beta)",
    "Install WebKitGTK 6.0 and mise with your package manager, then run this in a terminal:", "mise use -g github:syncshell/syncshell-gui", "Copy command"]);
  assert.equal(tui.text, "Install mise with your package manager, then run this in a terminal:");
  // On Arch one command installs it all, and Omarchy keeps its own.
  context.files = { pacman: "/usr/bin/pacman" };
  assert.deepEqual([context.commandWindow("gui").text, context.commandWindow("gui").copy], ["Run this in a terminal:",
    "sudo pacman -S --needed mise webkitgtk-6.0 && mise use -g github:syncshell/syncshell-gui"]);
  assert.equal(context.commandWindow("tui").copy, "sudo pacman -S --needed mise && mise use -g github:syncshell/syncshell-tui");
  context.programs.tui.needs = "";
  assert.equal(context.commandWindow("tui").copy, "mise use -g github:syncshell/syncshell-tui");
  context.missing = [];
  context.files = { "syncshell-tui": "/usr/bin/syncshell-tui", "syncshell-gui": "/home/me/.local/share/mise/shims/syncshell-gui" };
  assert.deepEqual([context.commandWindow("tui").copy, context.commandWindow("tui").button], ["/usr/bin/syncshell-tui", "Copy path"]);
  assert.deepEqual([context.commandWindow("gui").title, context.commandWindow("gui").text, context.commandWindow("gui").copy],
    ["Remove GUI (beta)", "Run this in a terminal:", "mise unuse -y -g github:syncshell/syncshell-gui"]);
});

const controllers = {
  caelestia: read("hosts/caelestia/controllers/PanelController.qml"),
  "dux-shell": read("hosts/dux-shell/controllers/PanelController.qml"),
  "illogical-impulse": read("hosts/illogical-impulse/controllers/PanelController.qml"),
};
const lift = (source, name) => source.match(new RegExp(`\n    function ${name}\\([^]*?\n    }\n`))?.[0] ?? "";

// One click on a program's button, and what the panel shows then.
function click(host, { found, isDefault }) {
  const copied = [], opened = [], notices = [], apps = {
    start: (name, done) => done(found), isDefault: () => isDefault, help: name => found ? "" : `no ${name}`,
    commandWindow: name => ({ title: `Install ${name}`, text: "Run this", copy: "the command", button: "Copy command", notice: "Copied.", repository: "https://example.org" }),
    copyText: text => copied.push(text),
  };
  const context = vm.createContext({ apps, service: { apps, actionNotice: "" }, view: { confirmation: null, form: "settings" }, confirmation: null, form: "", returnFocus: null, formVisible: false,
    acceptingResults: true, submittedAction: "", submitting: true, pending: true, appStarted: false, appWarning: "old", settingsOpen: true,
    Qt: { openUrlExternally: url => opened.push(url) }, reconcile() {}, restoreFocus() {}, restoreTrigger() {}, focusRequested() {}, showNotice: text => notices.push(text) });
  vm.runInContext(["startApp", "showAppCommand", "copyAppCommand", "openAppPage", "acceptConfirmation", "cancelConfirmation"]
    .map(name => lift(controllers[host], name)).join("") + "update = values => { view = { ...view, ...values }; }; appCommandCopied = () => { settingsOpen = false; };", context);
  context.startApp("tui");
  return { context, copied, opened, notices, shown: () => context.view.confirmation || context.confirmation };
}

for (const host of Object.keys(controllers)) test(`${host}: a click starts the program, offers to install it, or names the typo`, () => {
  const started = click(host, { found: true, isDefault: true });
  assert.deepEqual([started.context.appStarted, started.context.appWarning, started.shown()], [true, "", null]);
  const typo = click(host, { found: false, isDefault: false });
  assert.deepEqual([typo.context.appStarted, typo.context.appWarning, typo.shown()], [false, "no tui", null]);

  // The window works while something else runs, and closes both ways.
  const missing = click(host, { found: false, isDefault: true });
  assert.deepEqual([missing.context.appStarted, missing.context.appWarning], [false, ""]);
  assert.ok(missing.shown());
  missing.context.openAppPage();
  assert.deepEqual(missing.opened, ["https://example.org"]);
  missing.context.cancelConfirmation();
  assert.equal(missing.shown(), null);
  missing.context.startApp("tui");
  missing.context.acceptConfirmation(false);
  assert.deepEqual([missing.shown(), missing.copied], [null, ["the command"]]);
  assert.deepEqual([...missing.notices, missing.context.service.actionNotice].filter(Boolean), ["Copied."]);
});

test("one row in every shell, and the line below without the keys of the buttons", () => {
  const row = ["[w]", "ebUI", "[T]", "[G]", "Rescan all folders", "Settings"];
  for (const host of ["caelestia", "dux-shell", "illogical-impulse", "noctalia"]) {
    const extension = host === "noctalia" ? "luau" : "qml", footer = read(`hosts/${host}/ui/FooterActions.${extension}`);
    const places = row.map(text => footer.lastIndexOf(`"${text}"`));
    assert.ok(places.every((at, index) => at >= 0 && (index === 0 || at > places[index - 1])), `${host}: ${places}`);
    assert.doesNotMatch(footer, /Refresh|To be added/, host);
    const hint = read(`hosts/${host}/ui/FooterShortcutHint.${extension}`);
    assert.doesNotMatch(hint, /ebUI/, host);
    assert.match(hint, /"r", "escan"[^]*"p", "ause\/continue"[^]*"s", "ettings"/, host);
  }
});

test("beside a started program the panel lets go of the keyboard until it needs it", () => {
  const caelestia = read("hosts/caelestia/CaelestiaPanel.qml"), dux = read("hosts/dux-shell/ui/SyncshellPanelPopup.qml");
  const illogical = read("hosts/illogical-impulse/IllogicalPanel.qml");
  const aside = (source, controller, more = {}) => vm.runInNewContext(source.match(/property bool stepAside: (.+)/)[1], { controller, ...more });
  for (const source of [caelestia, dux]) {
    assert.equal(aside(source, { appStarted: true, keyboardNeeded: false }), true);
    assert.equal(aside(source, { appStarted: true, keyboardNeeded: true }), false);
    assert.equal(aside(source, { appStarted: false, keyboardNeeded: false }), false);
  }
  assert.equal(aside(illogical, { appStarted: true, drift: null }, { sideVisible: false }), true);
  assert.equal(aside(illogical, { appStarted: true, drift: null }, { sideVisible: true }), false);
  assert.match(caelestia, /HyprlandFocusGrab {\s+active: root\.active && !root\.stepAside/);
  assert.match(illogical, /active: root\.host\.family === "waffle" && !root\.stepAside/);
});

test("noctalia has the same programs, words and scripts", () => {
  const luau = read("hosts/noctalia/controllers/AppController.luau");
  const programs = vm.runInNewContext(shared.match(/programs: (\({[^]*?\n        }\))/)[1], { installWebView: "" });
  for (const app of Object.values(programs))
    for (const value of Object.values(app).filter(Boolean)) assert.ok(luau.includes(`"${value}"`), value);
  const words = shared.match(/function (?:help|commandWindow)\([^]*?\n    }\n/g).join("").matchAll(/"([^"\n]*)"/g);
  for (const [, text] of words) assert.ok(luau.includes(text.trim()), text);
  const script = name => vm.runInNewContext(shared.match(new RegExp(`${name}Script: ('.*')`))[1]);
  for (const name of ["lookup", "terminal"])
    assert.equal(luau.match(new RegExp(`Apps\\.${name}Script = \\[\\[([^]*?)\\]\\]\n`))[1], script(name).replaceAll("\t", "\\t").replaceAll("\n", "\\n"));
});

test("noctalia waits for a window program that gives up right away, and leaves one that stays", () => {
  const script = read("hosts/noctalia/controllers/AppController.luau").match(/windowScript = \[\[([^]*?)\]\]/)[1].replace("-lt 50", "-lt 5");
  const folder = mkdtempSync(`${tmpdir()}/syncshell-window-`), run = body => {
    writeFileSync(`${folder}/tool`, `#!/bin/sh\n${body}\n`);
    chmodSync(`${folder}/tool`, 0o755);
    return spawnSync("sh", ["-c", script, "sh", `${folder}/tool`], { encoding: "utf8" }).status;
  };
  try {
    assert.deepEqual([run("exit 3"), run("exit 0")], [3, 0]);
    assert.equal(run(`echo $$ > ${folder}/pid; exec sleep 30`), 0);
    process.kill(Number(readFileSync(`${folder}/pid`, "utf8")));
  } finally {
    rmSync(folder, { recursive: true });
  }
});

test("every shell's settings name the two programs, and leave them out by default", () => {
  assert.match(read("integrations/caelestia/Settings.qml"), /tuiCommand: "default"\n\s+property string guiCommand: "default"/);
  assert.match(read("hosts/dux-shell/controllers/SettingsController.qml"), /tuiCommand: "default",\n\s+guiCommand: "default"/);
  assert.match(read("hosts/illogical-impulse/controllers/SettingsController.qml"), /tuiCommand: "default",\n\s+guiCommand: "default"/);
  assert.match(read("integrations/noctalia/plugin.toml"), /key = "tuiCommand"\ntype = "string"\n.+\ndefault = "default"\n\n\[\[setting\]\]\nkey = "guiCommand"/);
  for (const host of ["caelestia", "dux-shell", "illogical-impulse"]) {
    const page = read(`hosts/${host}/ui/SettingsPage.qml`);
    assert.match(page, /defaultFound\(modelData\) \? "Remove " : "Install "/, host);
    assert.match(page, /"tuiCommand"[^]*"guiCommand"/, host);
  }
  assert.match(read("hosts/noctalia/ui/SettingsMenu.luau"), /app\("tui"\),\s+app\("gui"\),/);
});

test("programs are found where mise puts them, also when the session does not look there", () => {
  const scripts = [vm.runInNewContext(shared.match(/lookupScript: ('.*')/)[1]), read("hosts/noctalia/controllers/AppController.luau").match(/lookupScript = \[\[(.*?)\]\]/s)[1]];
  assert.equal(scripts[0], scripts[1]);
  const home = mkdtempSync(`${tmpdir()}/syncshell-home-`), program = path => {
    mkdirSync(path.replace(/[^/]+$/, ""), { recursive: true });
    writeFileSync(path, "#!/bin/sh\n");
    chmodSync(path, 0o755);
    return path;
  };
  const look = env => spawnSync("/bin/sh", ["-c", scripts[0], "sh", "one", "two"], { encoding: "utf8", env: { HOME: home, PATH: "/usr/bin", ...env } }).stdout;
  try {
    const shim = program(`${home}/.local/share/mise/shims/one`), local = program(`${home}/.local/bin/two`);
    assert.equal(look({}), `one\t${shim}\ntwo\t${local}\n`);
    assert.equal(look({ MISE_DATA_DIR: `${home}/elsewhere` }), `one\t\ntwo\t${local}\n`);
    // The session's own path comes first.
    const own = program(`${home}/own/two`);
    assert.equal(look({ PATH: `${home}/own:/usr/bin` }), `one\t${shim}\ntwo\t${own}\n`);
  } finally {
    rmSync(home, { recursive: true });
  }
});
