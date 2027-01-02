#!/usr/bin/env node
// node tools/automerge.mjs <PR>
// Turns on auto-merge, but only if GitHub itself enforces all checks: without
// branch rules "gh pr merge --auto" would merge immediately.
// Before that it writes the bugs left for later to their issues (see tools/defer.mjs).
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { git, ROOT } from './lib/common.mjs';
import { deferAll } from './lib/defer.mjs';
import { localChanges } from './lib/diff.mjs';
import { gh, issueAccess, missingProtection } from './lib/gh.mjs';

const pr = process.argv[2];
if (!/^\d+$/.test(pr ?? '')) { console.log('usage: node tools/automerge.mjs <PR number>'); process.exit(2); }
const rules = gh(['api', 'repos/{owner}/{repo}/rules/branches/main'], { allowFail: true });
const missing = rules.ok ? missingProtection(JSON.parse(rules.out)) : ['branch rules'];
if (missing.length) {
  console.log(`RESULT: NOT ENABLED - main is not protected (${missing.join(', ')}). A human must merge this PR. See docs/automation/setup.md`);
  process.exit(1);
}
// The logs are read from this folder, so it has to hold exactly what the PR holds.
const { headRefOid, state } = JSON.parse(gh(['pr', 'view', pr, '--json', 'headRefOid,state']).out);
if (state !== 'OPEN') {
  console.log(`RESULT: NOT ENABLED - PR ${pr} is ${state}`);
  process.exit(1);
}
if (git(['rev-parse', 'HEAD']).trim() !== headRefOid || git(['status', '--porcelain']).trim()) {
  console.log('RESULT: NOT ENABLED - run this on the branch of the PR, with everything committed and pushed');
  process.exit(1);
}
const logs = localChanges('origin/main')
  .filter((f) => f.status !== 'removed' && /^docs\/automation\/log\/.+\.json$/.test(f.path))
  .map((f) => JSON.parse(readFileSync(join(ROOT, f.path), 'utf8')));
const { problems, posted } = deferAll(logs, issueAccess);
if (problems.length) {
  console.log(`RESULT: NOT ENABLED - ${problems.join('; ')}`);
  process.exit(1);
}
if (posted.length) console.log(`bugs left for later are written to ${posted.map((n) => `#${n}`).join(', ')}`);
gh(['pr', 'merge', pr, '--auto', '--squash', '--delete-branch']);
console.log('RESULT: auto-merge is on; GitHub merges when every required check is green');
