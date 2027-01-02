import { readFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { join, resolve } from 'node:path';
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
