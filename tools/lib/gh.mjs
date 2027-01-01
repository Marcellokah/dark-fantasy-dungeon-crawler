import { spawnSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { ROOT } from './common.mjs';

const installed = 'C:/Program Files/GitHub CLI/gh.exe';
const bin = process.platform === 'win32' && existsSync(installed) ? installed : 'gh';
export const REQUIRED = ['game-tests', 'repo-checks', 'human-gate'];

export function gh(args, { input, allowFail = false } = {}) {
  const r = spawnSync(bin, args, { cwd: ROOT, encoding: 'utf8', input });
  if (r.status !== 0 && !allowFail) throw new Error(`gh ${args.slice(0, 3).join(' ')}: ${r.stderr || r.error}`);
  return { ok: r.status === 0, out: r.stdout ?? '', err: r.stderr ?? '' };
}

/** Required checks that GitHub does not enforce on main. */
export function missingProtection(rules) {
  const enforced = rules.filter((r) => r.type === 'required_status_checks').flatMap((r) => r.parameters.required_status_checks.map((c) => c.context));
  return REQUIRED.filter((c) => !enforced.includes(c));
}
