import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { cpSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { git, ROOT } from '../lib/common.mjs';
import { PLUGIN, PLUGIN_FIX, pluginInstalled } from '../lib/plugin.mjs';

/** A Claude settings folder with this install list. Text is written as it is. */
function withList(content, run) {
  const dir = mkdtempSync(join(tmpdir(), 'plugin-'));
  const file = join(dir, 'plugins', 'installed_plugins.json');
  try {
    mkdirSync(join(dir, 'plugins'));
    if (content !== undefined) writeFileSync(file, typeof content === 'string' ? content : JSON.stringify(content));
    return run({ dir, file });
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}
const list = (...entries) => ({ version: 2, plugins: { [PLUGIN]: entries } });
const installed = (content, root = ROOT) => withList(content, ({ file }) => pluginInstalled({ root, file }));

test('a plugin for the user or for this folder counts as installed', () => {
  assert.equal(installed(list({ scope: 'user' })), true);
  assert.equal(installed(list({ scope: 'managed' })), true);
  assert.equal(installed(list({ scope: 'project', projectPath: ROOT })), true);
  assert.equal(installed(list({ scope: 'project', projectPath: tmpdir() }, { scope: 'user' })), true);
});
test('a plugin for another folder does not count', () => {
  assert.equal(installed(list({ scope: 'project', projectPath: tmpdir() })), false);
  assert.equal(installed(list({ scope: 'project', projectPath: join(ROOT, 'game') })), false);
  assert.equal(installed(list({ scope: 'project', projectPath: '' }), process.cwd()), false, 'an empty path is not this folder');
  assert.equal(installed({ version: 2, plugins: { 'other@market': [{ scope: 'user' }] } }), false);
});
test('Windows paths match in any letter case', { skip: process.platform !== 'win32' }, () => {
  assert.equal(installed(list({ scope: 'project', projectPath: ROOT.toUpperCase() })), true);
  assert.equal(installed(list({ scope: 'project', projectPath: ROOT.toLowerCase() })), true);
});
test('a missing or damaged list means not installed, never a crash', () => {
  for (const content of [undefined, '', '{', 'null', '[]', { plugins: null }, list(null), list({}), { plugins: { [PLUGIN]: 'x' } }]) {
    assert.equal(installed(content), false, JSON.stringify(content));
  }
});

const run = (root, script, dir) => spawnSync(process.execPath, [join(root, script)], { cwd: root, encoding: 'utf8', env: { ...process.env, CLAUDE_CONFIG_DIR: dir } }).stdout;
/** The hook marks the patch notes as read, so it never runs in the real repository. */
function hookIn(dir) {
  const root = join(dir, 'repo');
  for (const path of ['tools/lib', '.claude/hooks']) cpSync(join(ROOT, path), join(root, path), { recursive: true });
  git(['init', '-q', '-b', 'main'], { cwd: root });
  return run(root, '.claude/hooks/session-start.mjs', dir);
}
test('the fix installs for every folder', () => {
  assert.equal(PLUGIN_FIX, 'claude plugin install godot-prompter@godot-prompter-marketplace --scope user');
});
test('the doctor and the session start speak up only when the plugin is missing', () => {
  withList(undefined, ({ dir }) => {
    assert.ok(run(ROOT, 'tools/doctor.mjs', dir).includes(`MISS Godot skills (plugin)  ->  ${PLUGIN_FIX}`));
    assert.ok(hookIn(dir).includes(PLUGIN_FIX));
  });
  withList(list({ scope: 'user' }), ({ dir }) => {
    assert.ok(run(ROOT, 'tools/doctor.mjs', dir).includes('OK   Godot skills (plugin)'));
    const quiet = hookIn(dir);
    assert.match(quiet, /Ág: main/, 'the hook really ran');
    assert.ok(!quiet.includes(PLUGIN_FIX));
  });
});
