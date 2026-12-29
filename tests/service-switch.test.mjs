// With control allowed, every shell shows the switch for the service as a
// distribution ships it: that one names no configuration path. The arguments
// come from each shell's own files, the answer from the real core.
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { chmodSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { after, test } from "node:test";
import vm from "node:vm";

const read = path => readFileSync(new URL(`../${path}`, import.meta.url), "utf8");
const run = (code, values) => vm.runInContext(code, vm.createContext(values));
const one = (source, pattern) => {
  const found = source.match(pattern);
  assert.ok(found, `not found: ${pattern}`);
  return found[1] ?? found[0];
};

const home = mkdtempSync(join(tmpdir(), "syncshell-switch-"));
after(() => rmSync(home, { recursive: true, force: true }));
const configDirectory = join(home, ".local/state/syncthing"), config = join(configDirectory, "config.xml");
mkdirSync(configDirectory, { recursive: true });
mkdirSync(join(home, "bin"));
// Nothing listens there: a stopped service.
writeFileSync(config, '<configuration><gui tls="false"><address>127.0.0.1:9</address><apikey>abcdefabcdefabcdef</apikey></gui></configuration>');

const packaged = "/usr/bin/syncthing serve --no-browser --no-restart";

// The core's answer: may this panel switch the service?
async function mayControl(args, invocation) {
  const systemctl = join(home, "bin/systemctl");
  writeFileSync(systemctl, `#!/bin/sh\ncat <<'EOF'\nLoadState=loaded\nActiveState=inactive\nSubState=dead\nUnitFileState=enabled\nFragmentPath=/usr/lib/systemd/user/syncthing.service\nExecStart={ path=/usr/bin/syncthing ; argv[]=${invocation} ; ignore_errors=no }\nEnvironment=STLOGFORMATTIMESTAMP=\nNRestarts=0\nInactiveExitTimestampMonotonic=0\nEOF\n`);
  chmodSync(systemctl, 0o755);
  const architecture = { x64: "x86_64", arm64: "aarch64" }[process.arch];
  const core = spawn(fileURLToPath(new URL(`../bin/${architecture}/syncshell-core`, import.meta.url)), ["stream", ...args],
    { env: { HOME: home, PATH: `${join(home, "bin")}:/usr/bin:/bin` }, stdio: ["pipe", "pipe", "ignore"] });
  const timer = setTimeout(() => core.kill(), 10000);
  try {
    let text = "";
    for await (const chunk of core.stdout) {
      text += chunk;
      const lines = text.split("\n");
      text = lines.pop();
      for (const line of lines) {
        const message = JSON.parse(line);
        if (message.type === "snapshot" && message.state.lifecycle?.activeState) return message.state.lifecycle.canControl;
        // Without permission the core never asks for the service.
        if (message.type === "snapshot" && message.state.connection?.phase === "error") return message.state.lifecycle?.canControl ?? false;
      }
    }
    assert.fail("the core reported no service state");
  } finally {
    clearTimeout(timer);
    core.kill();
  }
}

const Paths = vm.createContext({});
vm.runInContext(read("shared/Paths.js").replace(".pragma library", ""), Paths);
// Dux, Caelestia and Illogical hand their policy to the shared service.
function sharedArguments(lifecyclePolicy) {
  const source = read("shared/AdapterService.qml");
  const values = { lifecyclePolicy, probeIntervalSeconds: 15, eventPollSeconds: 1, refreshIntervalSeconds: 60, desiredServiceState: "enabled", desktopAuthorized: true,
    profilePolicy: {}, configPath: "", endpoint: "", credentialFile: "", tlsCertificate: "", expectedDeviceId: "" };
  values.lifecycleAuthorized = run(one(source, /property bool lifecycleAuthorized: ([^]+?)\n    \/\//), values);
  return run(one(source, /^    function startupArguments\(\) {[^]*?^    }/m) + "startupArguments()", values);
}

// What each shell starts its core with. `lifecycleConfig` is the user's own path.
const shells = {
  omarchy: () => run(one(read("hosts/omarchy/OmarchyService.qml"), /startupArguments: (\[.+\])/),
    { root: { probeIntervalSeconds: 15, eventPollSeconds: 1, configuredServiceState: "enabled" } }),
  "dux-shell"(lifecycleAuthorized, lifecycleConfig) {
    const source = read("hosts/dux-shell/controllers/SettingsController.qml"), root = { owner: "omarchy-QOL/syncshell" };
    const defaults = run(one(source, /property var defaults: (\({[^]*?}\))/), { root });
    const values = { ...defaults, lifecycleAuthorized, lifecycleConfig };
    const error = run(one(source, /^    function validate\(data\) {[^]*?^    }/m) + "validate(data)", { defaults, owner: root.owner, Paths, data: { syncshell: values } });
    assert.equal(error, "");
    return sharedArguments(run(one(read("hosts/dux-shell/DuxShellService.qml"), /lifecyclePolicy: (\({[^]*?}\))/), { settingsController: { values } }));
  },
  caelestia(lifecycleAuthorized, lifecycleConfig) {
    const settings = Object.fromEntries([...read("integrations/caelestia/Settings.qml").matchAll(/property \w+ (\w+): (.+)/g)]
      .map(([, key, value]) => [key, JSON.parse(value)]));
    Object.assign(settings, { lifecycleAuthorized, lifecycleConfig });
    const error = run(one(read("hosts/caelestia/controllers/SettingsController.qml"), /^    function validate\(s\) {[^]*?^    }/m) + "validate(s)", { s: settings, Paths });
    assert.equal(error, "");
    return sharedArguments(run(one(read("hosts/caelestia/CaelestiaService.qml"), /lifecyclePolicy: (.+\? {[^]*?} : \({}\))/),
      { root: { preferences: { valid: true }, settings } }));
  },
  "illogical-impulse": (_, lifecycleConfig) => sharedArguments(run(one(read("hosts/illogical-impulse/IllogicalHost.qml"), /lifecyclePolicy: (\({[^]*?}\))/),
    { settingsController: { values: { lifecycleConfig } } })),
  // Luau does not run here; this block is simple enough to read as JavaScript.
  noctalia(lifecycleAuthorized, lifecycleConfig) {
    const block = one(read("hosts/noctalia/controllers/SettingsController.luau"), /^    if settings\.lifecycleAuthorized [^]*?^    end/m)
      .replace(/for _, arg in {(.+)} do/, "for (const arg of [$1]) {").replace(/if (.+) then/g, "if ($1) {").replace(/\bend\b/g, "}")
      .replace(/table\.insert\(args, (.+)\)/g, "args.push($1)").replace(/\band\b/g, "&&").replace(/~=/g, "!==");
    const unit = one(read("integrations/noctalia/plugin.toml"), /key = "lifecycleUnit"[^[]*?default = "(.+)"/);
    return run(`const args = ["--desktop-authorized"];\n${block}\nargs`, { settings: { lifecycleAuthorized, lifecycleUnit: unit, lifecycleConfig } });
  },
};
// Omarchy and Illogical always control the service; their own, by its name.
const asks = ["dux-shell", "caelestia", "noctalia"], takesPath = [...asks, "illogical-impulse"];

for (const [host, startup] of Object.entries(shells)) {
  test(`${host}: the packaged service gets its switch once control is allowed`, async () => {
    assert.equal(await mayControl(startup(true, ""), packaged), true);
    assert.equal(await mayControl(startup(true, ""), `${packaged} --home=${configDirectory}`), true);
  });
  test(`${host}: no switch for a service that runs another Syncthing`, async () => {
    assert.equal(await mayControl(startup(true, ""), `${packaged} --home=/somewhere/else`), false);
    // Another configuration is selected; the packaged service would run the default one.
    assert.equal(await mayControl([...startup(true, ""), "--config", config], packaged), false);
  });
  if (asks.includes(host)) test(`${host}: no switch without permission`, async () =>
    assert.equal(await mayControl(startup(false, ""), packaged), false));
  if (takesPath.includes(host)) test(`${host}: a given path is still checked exactly`, async () => {
    assert.equal(await mayControl(startup(true, config), `${packaged} --home=${configDirectory}`), true);
    assert.equal(await mayControl(startup(true, config), packaged), false);
    assert.equal(await mayControl(startup(true, "/somewhere/else/config.xml"), `${packaged} --home=${configDirectory}`), false);
  });
}

test("caelestia: a relative path or a loose unit name is refused", () => {
  const source = one(read("hosts/caelestia/controllers/SettingsController.qml"), /^    function validate\(s\) {[^]*?^    }/m);
  const settings = { schemaVersion: 1, icon: "themed", probeSeconds: 15, refreshSeconds: 60, webUiStyle: "default",
    lifecycleAuthorized: true, lifecycleUnit: "syncthing.service", lifecycleConfig: "" };
  const refused = change => run(source + "validate(s)", { s: { ...settings, ...change } }) !== "";
  assert.deepEqual([{}, { lifecycleConfig: "/a/config.xml" }, { lifecycleConfig: "config.xml" }, { lifecycleUnit: "syncthing*" }, { lifecycleUnit: "" }]
    .map(refused), [false, false, true, true, true]);
});
