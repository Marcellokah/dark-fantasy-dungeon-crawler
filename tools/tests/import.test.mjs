import assert from 'node:assert/strict';
import { existsSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { ensureImported } from '../lib/common.mjs';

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
