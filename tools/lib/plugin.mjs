import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs';
import { homedir } from 'node:os';
import { basename, delimiter, join, resolve } from 'node:path';
import { ROOT } from './common.mjs';

export const PLUGIN = 'godot-prompter@godot-prompter-marketplace';
// User scope: a project install belongs to one folder, and every session works in a worktree of its own.
export const PLUGIN_FIX = `claude plugin install ${PLUGIN} --scope user`;

const installList = () => join(process.env.CLAUDE_CONFIG_DIR || join(homedir(), '.claude'), 'plugins', 'installed_plugins.json');
const samePath = (a, b) => {
  const [x, y] = [resolve(a), resolve(b)];
  return process.platform === 'win32' ? x.toLowerCase() === y.toLowerCase() : x === y;
};

/** Is the plugin with the Godot skills installed for every folder, or for this one? */
export function pluginInstalled({ root = ROOT, file = installList() } = {}) {
  let entries;
  try {
    entries = JSON.parse(readFileSync(file, 'utf8'))?.plugins?.[PLUGIN];
  } catch {
    return false;
  }
  if (!Array.isArray(entries)) return false;
  return entries.some((e) => e?.scope === 'user' || e?.scope === 'managed'
    || (typeof e?.projectPath === 'string' && e.projectPath && samePath(e.projectPath, root)));
}

const windows = process.platform === 'win32';
const onPath = (env) => (env.PATH ?? env.Path ?? '').split(delimiter).map((dir) => dir.replaceAll('"', '')).filter(Boolean)
  .some((dir) => (windows ? ['claude.exe', 'claude.cmd', 'claude.ps1'] : ['claude']).some((name) => existsSync(join(dir, name))));

// The app may delete an old version at any moment, so what cannot be read is skipped.
// No globSync: the doctor must still start on an old Node, to say that it is too old.
const names = (dir) => { try { return readdirSync(dir); } catch { return []; } };
const modified = (file) => { try { return statSync(file).mtimeMs; } catch { return 0; } };

/** The Claude Code inside the desktop app: the one running this session, otherwise the newest on the disk. */
function bundledClaude(env) {
  const own = env.CLAUDE_CODE_EXECPATH;
  if (own && /^claude(\.exe)?$/i.test(basename(own)) && existsSync(own)) return own;
  if (!env.LOCALAPPDATA) return null;
  const inside = (dirs) => dirs.flatMap((dir) => names(dir).map((name) => join(dir, name)));
  const apps = inside([join(env.LOCALAPPDATA, 'Claude-Data')]).map((app) => join(app, 'claude-code'));
  const found = inside(inside(apps)).map((build) => join(build, 'claude.exe')).map((file) => ({ file, time: modified(file) }));
  return found.filter((f) => f.time).sort((a, b) => b.time - a.time)[0]?.file ?? null;
}

/** The install command that works on this computer: with only the desktop app there is no claude command. */
export function pluginFix(env = process.env) {
  if (onPath(env)) return PLUGIN_FIX;
  const file = bundledClaude(env);
  if (!file) return PLUGIN_FIX;
  // PowerShell also takes curly apostrophes for quotes.
  const quoted = windows ? `& '${file.replace(/['\u2018-\u201b]/g, '$&$&')}'` : `'${file.replaceAll("'", "'\\''")}'`;
  return quoted + PLUGIN_FIX.slice('claude'.length);
}
