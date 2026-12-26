// A host file that its package leaves out breaks the plugin only in the shell.
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import test from "node:test";

const at = path => new URL(`../${path}`, import.meta.url);

for (const [host, list] of [["dux-shell", "dux-shell"], ["caelestia", "caelestia"]]) {
  test(`the ${host} package holds every file of its host`, () => {
    const packed = new Set(readFileSync(at(`integrations/${list}/qml-files.txt`), "utf8").split("\n"));
    const files = readdirSync(at(`hosts/${host}/`), { recursive: true })
      .filter(name => /\.(qml|js)$/.test(name)).map(name => `hosts/${host}/${name}`);
    assert.ok(files.length > 20);
    assert.deepEqual(files.filter(name => !packed.has(name)), []);
  });
}
