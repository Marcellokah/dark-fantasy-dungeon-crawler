import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { cpSync, existsSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { ensureImported, ROOT } from '../lib/common.mjs';

function game(t) {
  const dir = mkdtempSync(join(tmpdir(), 'import-'));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  const calls = [];
  const start = (code) => async (args) => { calls.push(args); return { code, out: 'why it failed' }; };
  return { dir, calls, start, cache: join(dir, '.godot') };
}

test('a fresh folder is imported first', async (t) => {
  const { dir, calls, start } = game(t);
  await ensureImported(start(0), dir);
  assert.deepEqual(calls, [['--headless', '--path', dir, '--import']]);
});

test('a killed import is repeated, a finished one is not', async (t) => {
  const { dir, calls, start, cache } = game(t);
  mkdirSync(cache);
  writeFileSync(join(cache, 'global_script_class_cache.cfg'), ''); // Godot writes it long before the end.
  await ensureImported(start(0), dir);
  assert.equal(calls.length, 1);
  await ensureImported(start(0), dir);
  assert.equal(calls.length, 1);
});

test('a failed import is reported and leaves nothing behind', async (t) => {
  const { dir, start, cache } = game(t);
  mkdirSync(cache);
  await assert.rejects(ensureImported(start(1), dir), /first import failed \(exit 1\)[^]*why it failed/);
  assert.equal(existsSync(cache), false);
});

// Node stands in for Godot: it refuses --headless, so every import fails.
// Always in a copy: a failed import deletes the cache of the folder it runs in.
function brokenGodot(t, args) {
  const dir = mkdtempSync(join(tmpdir(), 'no-import-'));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  cpSync(join(ROOT, 'tools'), join(dir, 'tools'), { recursive: true });
  mkdirSync(join(dir, 'game', 'tests'), { recursive: true });
  return spawnSync(process.execPath, args, { cwd: dir, encoding: 'utf8', env: { ...process.env, GODOT_BIN: process.execPath } });
}

test('every tool imports a fresh folder before it runs Godot', (t) => {
  const r = brokenGodot(t, ['tools/screenshot.mjs', '--scene', 'res://a.tscn']);
  assert.notEqual(r.status, 0);
  assert.match(r.stderr, /first import failed/);
});

test('the test run stops with a clear result when the import fails', (t) => {
  for (const extra of [[], ['--no-import']]) {
    const r = brokenGodot(t, ['tools/test.mjs', ...extra]);
    assert.equal(r.status, 1);
    assert.match(r.stdout, /^RESULT: FAIL - import failed/m);
  }
});

test('calls at the same time share one import', (t) => {
  const code = "import { importOnce } from './tools/lib/common.mjs'; const [a, b] = [importOnce(), importOnce()]; a.catch(() => {}); console.log(a === b);";
  const r = brokenGodot(t, ['--input-type=module', '-e', code]);
  assert.match(r.stdout, /^true/);
});
