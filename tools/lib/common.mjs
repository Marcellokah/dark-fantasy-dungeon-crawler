import { spawn, spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

export const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
export const GAME = join(ROOT, 'game');
export const GODOT_VERSION = '4.8';

export function git(args, { cwd = ROOT, allowFail = false } = {}) {
  const r = spawnSync('git', args, { cwd, encoding: 'utf8', maxBuffer: 64 * 1024 * 1024 });
  if (r.status !== 0 && !allowFail) throw new Error(`git ${args.join(' ')}: ${r.stderr || r.error}`);
  return r.status === 0 ? r.stdout : '';
}

/** GODOT_BIN, then the winget install, then PATH. */
export function findGodot() {
  if (process.env.GODOT_BIN) return process.env.GODOT_BIN;
  if (process.platform === 'win32' && process.env.LOCALAPPDATA) {
    const base = join(process.env.LOCALAPPDATA, 'Microsoft', 'WinGet', 'Packages');
    for (const dir of existsSync(base) ? readdirSync(base) : []) {
      if (!dir.startsWith('GodotEngine.GodotEngine_')) continue;
      const exe = readdirSync(join(base, dir)).find((f) => f.includes(`v${GODOT_VERSION}-`) && f.endsWith('_console.exe'));
      if (exe) return join(base, dir, exe);
    }
  }
  for (const name of ['godot_console', 'godot']) {
    const r = spawnSync(name, ['--version'], { encoding: 'utf8' });
    if (r.status === 0) return name;
  }
  return null;
}

const importMark = (game) => join(game, '.godot', 'import-finished');
function markImported(game) {
  mkdirSync(join(game, '.godot'), { recursive: true });
  writeFileSync(importMark(game), '');
}

/**
 * A fresh worktree has no import cache: without it scripts and textures do not load, so it is made first.
 * start(args) runs Godot. Godot fills .godot from the first second, so an import that was killed looks
 * finished: only our own mark, written after a successful one, counts.
 */
export async function ensureImported(start, game = GAME) {
  const cache = join(game, '.godot');
  if (existsSync(importMark(game))) return;
  const made = await start(['--headless', '--path', game, '--import']);
  if (made.code === 0) { markImported(game); return; }
  // A half-made cache would hide the problem from the next run.
  rmSync(cache, { recursive: true, force: true, maxRetries: 5 });
  throw new Error(`The first import failed (exit ${made.code}${made.timedOut ? ', timeout' : ''}):\n${made.out.trim().slice(-2000)}`);
}

// Shared by every call in this process: two imports at once would spoil each other.
let importing;
export const importOnce = () => (importing ??= ensureImported(startGodot));

/** Runs Godot and captures its output. A hang is killed and reported as a failure. */
export async function runGodot(args, options = {}) {
  if (!args.includes('--import')) await importOnce();
  const result = await startGodot(args, options);
  if (args.includes('--import') && args.includes(GAME) && result.code === 0) markImported(GAME);
  return result;
}

function startGodot(args, { timeoutMs = 120_000, env = {} } = {}) {
  const bin = findGodot();
  if (!bin) throw new Error(`Godot ${GODOT_VERSION} not found. Set GODOT_BIN or run: node tools/doctor.mjs`);
  return new Promise((resolve, reject) => {
    const p = spawn(bin, args, { cwd: ROOT, env: { ...process.env, ...env } });
    let out = '';
    let timedOut = false;
    const timer = setTimeout(() => { timedOut = true; p.kill('SIGKILL'); }, timeoutMs);
    p.stdout.on('data', (d) => { out += d; });
    p.stderr.on('data', (d) => { out += d; });
    p.on('error', (e) => { clearTimeout(timer); reject(e); });
    p.on('close', (code) => {
      clearTimeout(timer);
      resolve({ code: timedOut ? -1 : code, timedOut, out: out.replace(/\x1b\[[0-9;?]*[A-Za-z]/g, '') });
    });
  });
}

/** Where Godot keeps user:// (APPDATA on Windows, XDG_DATA_HOME on Linux). */
export const userDataEnv = (dir) => ({ APPDATA: dir, XDG_DATA_HOME: dir });

/** Runs Godot with a user:// folder of its own, so saves and settings of two runs never meet. */
export function runWithOwnUserData(args, dir, options = {}) {
  mkdirSync(dir, { recursive: true });
  return runGodot(args, { ...options, env: userDataEnv(dir) });
}

export function option(name, fallback = undefined) {
  const i = process.argv.indexOf(`--${name}`);
  return i === -1 ? fallback : process.argv[i + 1];
}
export const flag = (name) => process.argv.includes(`--${name}`);
