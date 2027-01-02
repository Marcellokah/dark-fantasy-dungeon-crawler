#!/usr/bin/env node
// One-time GitHub setup. Shows the plan; --apply makes the changes.
import { flag } from './lib/common.mjs';
import { gh, REQUIRED } from './lib/gh.mjs';

const labels = [['needs-human', 'D93F0B', '3 javítókör után is hibás, fejlesztő döntése kell'], ['automation', '5319E7', 'A fejlesztési folyamat javítása'], ['story', '0E8A16', 'Forgatókönyv és világ']];
const ruleset = {
  name: 'protect-main', target: 'branch', enforcement: 'active',
  conditions: { ref_name: { include: ['~DEFAULT_BRANCH'], exclude: [] } },
  rules: [
    { type: 'deletion' }, { type: 'non_fast_forward' },
    { type: 'pull_request', parameters: { required_approving_review_count: 0, dismiss_stale_reviews_on_push: true, require_code_owner_review: false, require_last_push_approval: false, required_review_thread_resolution: false } },
    { type: 'required_status_checks', parameters: { strict_required_status_checks_policy: false, required_status_checks: REQUIRED.map((context) => ({ context })) } },
  ],
};
if (!flag('apply')) {
  console.log(`Labels: ${labels.map((l) => l[0]).join(', ')}\nRepository: auto-merge on, squash only, delete merged branches\nProtection of main: PR required, no force push, required checks: ${REQUIRED.join(', ')}\n\nNothing changed. To apply: node tools/setup-github.mjs --apply`);
  process.exit(0);
}
for (const [name, color, description] of labels) gh(['label', 'create', name, '--color', color, '--description', description, '--force']);
gh(['api', '-X', 'PATCH', 'repos/{owner}/{repo}', '-F', 'allow_auto_merge=true', '-F', 'allow_squash_merge=true', '-F', 'allow_merge_commit=false', '-F', 'allow_rebase_merge=false', '-F', 'delete_branch_on_merge=true']);
const existing = gh(['api', 'repos/{owner}/{repo}/rulesets'], { allowFail: true });
const old = existing.ok && JSON.parse(existing.out).find((r) => r.name === ruleset.name);
const r = gh(['api', '-X', old ? 'PUT' : 'POST', `repos/{owner}/{repo}/rulesets${old ? `/${old.id}` : ''}`, '--input', '-'], { input: JSON.stringify(ruleset), allowFail: true });
console.log(r.ok ? 'RESULT: done' : `RESULT: main is NOT protected. A private repo needs a paid GitHub plan for this.\n${r.err}`);
process.exit(r.ok ? 0 : 1);
