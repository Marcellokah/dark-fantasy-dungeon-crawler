#!/usr/bin/env node
// node tools/automerge.mjs <PR>
// Turns on auto-merge, but only if GitHub itself enforces all checks: without
// branch rules "gh pr merge --auto" would merge immediately.
import { gh, missingProtection } from './lib/gh.mjs';

const pr = process.argv[2];
if (!/^\d+$/.test(pr ?? '')) { console.log('usage: node tools/automerge.mjs <PR number>'); process.exit(2); }
const rules = gh(['api', 'repos/{owner}/{repo}/rules/branches/main'], { allowFail: true });
const missing = rules.ok ? missingProtection(JSON.parse(rules.out)) : ['branch rules'];
if (missing.length) {
  console.log(`RESULT: NOT ENABLED - main is not protected (${missing.join(', ')}). A human must merge this PR. See docs/automation/setup.md`);
  process.exit(1);
}
gh(['pr', 'merge', pr, '--auto', '--squash', '--delete-branch']);
console.log('RESULT: auto-merge is on; GitHub merges when every required check is green');
