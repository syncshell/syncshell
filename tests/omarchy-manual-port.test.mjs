// "Manual port" shows the settings beside a copy of the template.
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { chmodSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { fileURLToPath } from "node:url";
import test from "node:test";

const script = fileURLToPath(new URL("../hosts/omarchy/scripts/syncthing-settings.sh", import.meta.url));

test("the settings and the template open in an editor that takes one file", () => {
  const dir = mkdtempSync(`${tmpdir()}/syncshell manual port.`);
  try {
    writeFileSync(`${dir}/template.toml`, "version = 2\n");
    writeFileSync(`${dir}/settings.toml`, "old = true\n");
    writeFileSync(`${dir}/omarchy`, `#!/bin/bash\n[[ $# == 3 ]] || exit 1\nprintf '%s\\n' "$*" >>"${dir}/opened"\n`);
    chmodSync(`${dir}/omarchy`, 0o755);
    const run = spawnSync("bash", [script, "compare", `${dir}/template.toml`, `${dir}/settings.toml`],
      { encoding: "utf8", env: { ...process.env, PATH: `${dir}:${process.env.PATH}`, XDG_RUNTIME_DIR: dir } });
    assert.equal(run.status, 0, run.stderr);
    const reference = run.stdout.trim();
    assert.equal(readFileSync(reference, "utf8"), "version = 2\n");
    // The settings come last, so they have the keyboard.
    assert.deepEqual(readFileSync(`${dir}/opened`, "utf8").trim().split("\n"),
      [`launch editor ${reference}`, `launch editor ${dir}/settings.toml`]);
  } finally {
    rmSync(dir, { recursive: true });
  }
});
