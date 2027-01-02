import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { cpSync, mkdirSync, mkdtempSync, readFileSync, rmSync, symlinkSync, utimesSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { test } from 'node:test';
import { git, ROOT } from '../lib/common.mjs';
import { PLUGIN, PLUGIN_FIX, pluginFix, pluginInstalled } from '../lib/plugin.mjs';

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
test('only Windows ignores the letter case of a path', () => {
  assert.equal(installed(list({ scope: 'project', projectPath: ROOT.toUpperCase() })), process.platform === 'win32');
});
test('a missing or damaged list means not installed, never a crash', () => {
  for (const content of [undefined, '', '{', 'null', '[]', { plugins: null }, list(null), list({}), { plugins: { [PLUGIN]: 'x' } }]) {
    assert.equal(installed(content), false, JSON.stringify(content));
  }
});

// Without a Claude Code of its own, so the command does not depend on the computer.
const run = (root, script, dir, env = {}) => spawnSync(process.execPath, [join(root, script)], { cwd: root, encoding: 'utf8', env: { ...process.env, CLAUDE_CONFIG_DIR: dir, CLAUDE_CODE_EXECPATH: '', LOCALAPPDATA: dir, ...env } }).stdout;
/** The hook marks the patch notes as read, so it never runs in the real repository. */
function hookIn(dir, env) {
  const root = join(dir, 'repo');
  for (const path of ['tools/lib', '.claude/hooks']) cpSync(join(ROOT, path), join(root, path), { recursive: true });
  git(['init', '-q', '-b', 'main'], { cwd: root });
  return run(root, '.claude/hooks/session-start.mjs', dir, env);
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

const TAIL = PLUGIN_FIX.slice('claude'.length);
const windows = process.platform === 'win32';
/** An empty computer; add() puts a file on it and returns its path. */
function computer(run) {
  const dir = mkdtempSync(join(tmpdir(), "it's O’Brien "));
  const add = (path, age = 0) => {
    const file = join(dir, path);
    mkdirSync(join(file, '..'), { recursive: true });
    writeFileSync(file, '');
    utimesSync(file, new Date(), new Date(Date.now() - age * 1000));
    return file;
  };
  try { return run({ dir, add }); } finally { rmSync(dir, { recursive: true, force: true }); }
}
const quoted = (file) => (windows ? `& '${file.replaceAll("'", "''").replaceAll('’', '’’')}'` : `'${file.replaceAll("'", "'\\''")}'`) + TAIL;

test('the short command is used when claude is on the PATH or nowhere', () => {
  computer(({ dir, add }) => {
    const env = { PATH: join(dir, 'bin'), LOCALAPPDATA: dir };
    assert.equal(pluginFix(env), PLUGIN_FIX, 'nowhere');
    assert.equal(pluginFix({}), PLUGIN_FIX, 'empty environment');
    env.CLAUDE_CODE_EXECPATH = add('app/claude.exe');
    add(windows ? 'bin/claude.cmd' : 'bin/claude');
    assert.equal(pluginFix(env), PLUGIN_FIX, 'on the PATH');
    assert.equal(pluginFix({ ...env, PATH: `"${env.PATH}"` }), PLUGIN_FIX, 'a quoted folder on the PATH');
  });
});
test('without claude on the PATH the copy inside the desktop app is used', () => {
  computer(({ dir, add }) => {
    const env = { PATH: join(dir, 'bin'), LOCALAPPDATA: dir };
    add('Claude-Data/claude_x/claude-code/2.1.9/aa/claude.exe', 200);
    const newest = add('Claude-Data/claude_x/claude-code/2.1.10/bb/claude.exe', 100);
    add('Claude-Data/claude_x/claude-code/2.1.1/cc/claude.exe', 300); // first by name, oldest by time
    assert.equal(pluginFix(env), quoted(newest), 'the newest one');
    assert.equal(pluginFix({ ...env, CLAUDE_CODE_EXECPATH: join(dir, 'gone', 'claude.exe') }), quoted(newest), 'a deleted version is skipped');
    assert.equal(pluginFix({ ...env, CLAUDE_CODE_EXECPATH: add('node.exe') }), quoted(newest), 'another program is not Claude Code');
    const own = add('app/claude.exe', 500);
    assert.equal(pluginFix({ ...env, CLAUDE_CODE_EXECPATH: own }), quoted(own), 'the one running this session first');
  });
});
test('the printed command really starts the copy it names', () => {
  computer(({ dir, add }) => {
    const copy = add(windows ? 'app/claude.exe' : 'app/claude');
    cpSync(process.execPath, copy);
    const command = pluginFix({ CLAUDE_CODE_EXECPATH: copy }).replace(TAIL, ' --version');
    const r = windows ? spawnSync('powershell', ['-NoProfile', '-Command', command], { encoding: 'utf8' }) : spawnSync('sh', ['-c', command], { encoding: 'utf8' });
    assert.equal(r.stdout.trim(), process.version, r.stderr);
  });
});
test('the doctor and the session start print the command of this computer', () => {
  computer(({ dir, add }) => {
    const env = { PATH: process.env.PATH ?? process.env.Path, CLAUDE_CODE_EXECPATH: add('app/claude.exe') };
    const wanted = pluginFix(env);
    assert.ok(run(ROOT, 'tools/doctor.mjs', dir, env).includes(`MISS Godot skills (plugin)  ->  ${wanted}`));
    assert.ok(hookIn(dir, env).includes(wanted));
  });
});
test('a version that disappears during the search is skipped', () => {
  computer(({ dir, add }) => {
    const env = { PATH: '', LOCALAPPDATA: dir };
    const gone = join(dir, 'Claude-Data/claude_x/claude-code/2.1.11/dd');
    mkdirSync(gone, { recursive: true });
    // Listed in the folder, but there is nothing behind it any more.
    symlinkSync(join(dir, 'nothing'), join(gone, 'claude.exe'), 'junction');
    add('Claude-Data/stray-file.txt');
    assert.equal(pluginFix(env), PLUGIN_FIX);
    const left = add('Claude-Data/claude_x/claude-code/2.1.10/bb/claude.exe', 100);
    assert.equal(pluginFix(env), quoted(left));
  });
});
test('the doctor and the session start load on a Node that is too old', () => {
  const seen = new Set();
  const visit = (file) => {
    if (seen.has(file)) return;
    seen.add(file);
    const text = readFileSync(file, 'utf8');
    const fs = [...text.matchAll(/import \{([^}]*)\} from 'node:fs'/g)].flatMap(([, list]) => list.split(',').map((name) => name.trim()));
    assert.ok(!fs.includes('globSync'), `${file}: globSync needs Node 22, without it the doctor cannot report the old version`);
    for (const [, path] of text.matchAll(/from '(\.[^']+)'/g)) visit(join(dirname(file), path));
  };
  visit(join(ROOT, 'tools/doctor.mjs'));
  visit(join(ROOT, '.claude/hooks/session-start.mjs'));
  assert.ok(seen.size > 4, 'the imports were followed');
});
