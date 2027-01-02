import { spawnSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { ROOT } from './common.mjs';
import { trusted } from './review.mjs';

const installed = 'C:/Program Files/GitHub CLI/gh.exe';
const bin = process.env.GH_BIN || (process.platform === 'win32' && existsSync(installed) ? installed : 'gh');
export const REQUIRED = ['game-tests', 'repo-checks', 'human-gate'];

export function gh(args, { input, allowFail = false } = {}) {
  const r = spawnSync(bin, args, { cwd: ROOT, encoding: 'utf8', input });
  if (r.status !== 0 && !allowFail) throw new Error(`gh ${args.slice(0, 3).join(' ')}: ${r.stderr || r.error}`);
  return { ok: r.status === 0, out: r.stdout ?? '', err: r.stderr ?? '' };
}

/** Reading and commenting on issues. Comments of strangers are left out. A pull request is not an issue; a network error throws. */
export const issueAccess = {
  issue(number) {
    const r = gh(['api', `repos/{owner}/{repo}/issues/${number}`], { allowFail: true });
    if (!r.ok) {
      if (/HTTP (404|410)/.test(r.err)) return null;
      throw new Error(`gh issue ${number}: ${r.err}`);
    }
    const found = JSON.parse(r.out);
    if (found.pull_request) return null;
    const comments = JSON.parse(gh(['api', '--paginate', '--slurp', `repos/{owner}/{repo}/issues/${number}/comments?per_page=100`]).out).flat();
    return { state: found.state.toUpperCase(), comments: comments.filter(trusted).map((c) => c.body ?? '') };
  },
  comment(number, body) {
    gh(['api', '-X', 'POST', `repos/{owner}/{repo}/issues/${number}/comments`, '--input', '-'], { input: JSON.stringify({ body }) });
  },
};

/** Required checks that GitHub does not enforce on main. */
export function missingProtection(rules) {
  const enforced = rules.filter((r) => r.type === 'required_status_checks').flatMap((r) => r.parameters.required_status_checks.map((c) => c.context));
  return REQUIRED.filter((c) => !enforced.includes(c));
}
