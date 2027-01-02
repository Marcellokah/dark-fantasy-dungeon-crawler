import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { cpSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { verdict } from '../../.claude/hooks/guard.mjs';
import { ROOT } from '../lib/common.mjs';
import { weakenedTests } from '../lib/risk.mjs';
import { gateDecision, lateChanges, nextStep, reviewBody } from '../lib/review.mjs';

const human = (login, state, commit_id = 'new', author_association = 'COLLABORATOR') => ({ user: { login, type: 'User' }, state, commit_id, author_association, body: '' });
const auto = (result, commit_id = 'new', author_association = 'COLLABORATOR') => ({ ...human('a', 'COMMENTED', commit_id, author_association), body: reviewBody(result, 'report') });
const gate = (reviews, { labels = [], noIssue = null } = {}) => gateDecision({ reviews, labels, noIssue, author: 'a', headSha: 'new' });

test('a passed automatic review of the latest commit is enough', () => {
  assert.equal(gate([auto('pass')]).state, 'success');
  assert.equal(gate([auto('fail'), auto('pass')]).state, 'success', 'the last verdict counts');
  assert.equal(gate([auto('pass'), human('a', 'COMMENTED')]).state, 'success', 'a plain comment changes nothing');
});
test('without a fresh, trusted pass the gate stays closed', () => {
  assert.equal(gate([]).state, 'pending');
  assert.equal(gate([auto('pass', 'old')]).state, 'pending');
  assert.equal(gate([auto('pass'), auto('fail')]).state, 'pending');
  assert.equal(gate([auto('pass', 'new', 'NONE')]).state, 'pending', 'anyone may comment in a public repository');
  assert.equal(gate([{ ...human('a', 'COMMENTED'), body: `I quote: ${reviewBody('pass', 'x')}` }]).state, 'pending');
  assert.equal(gate([auto('fail'), human('b', 'APPROVED')]).state, 'pending', 'an approval replaces the review only when fixing got stuck');
});
test('a stuck PR waits for a human', () => {
  const labels = ['needs-human'];
  assert.equal(gate([auto('pass')], { labels }).state, 'pending');
  assert.match(gate([auto('fail')], { labels }).description, /developer/);
  assert.equal(gate([auto('fail'), human('b', 'APPROVED')], { labels }).state, 'success');
});
test('a developer can always stop a PR, a stranger can not', () => {
  assert.equal(gate([auto('pass'), human('b', 'CHANGES_REQUESTED', 'old')]).state, 'failure');
  assert.equal(gate([auto('pass'), human('b', 'CHANGES_REQUESTED'), human('b', 'APPROVED')]).state, 'success');
  assert.equal(gate([auto('pass'), human('b', 'CHANGES_REQUESTED'), human('b', 'DISMISSED')]).state, 'success');
  assert.equal(gate([auto('pass'), human('x', 'CHANGES_REQUESTED', 'new', 'NONE')]).state, 'success');
});
test('a missing issue wins over everything', () => {
  assert.deepEqual(gate([auto('pass'), human('b', 'APPROVED')], { noIssue: 'no issue' }), { state: 'failure', description: 'no issue' });
});
test('only three failed fix rounds ask for a human', () => {
  const ok = { qa: 'PASS', reviewer: 'PASS', rounds: 0 };
  assert.equal(nextStep(ok).step, 'pass');
  assert.equal(nextStep({ ...ok, rounds: 3 }).step, 'pass');
  for (const failed of [{ qa: 'FAIL' }, { reviewer: 'FAIL' }]) {
    for (const rounds of [0, 1, 2]) assert.equal(nextStep({ ...ok, ...failed, rounds }).step, 'fix');
    assert.equal(nextStep({ ...ok, ...failed, rounds: 3 }).step, 'human');
  }
});
test('incomplete or unexplained results are refused', () => {
  const ok = { qa: 'PASS', reviewer: 'PASS', rounds: 0 };
  for (const bad of [{ qa: undefined }, { reviewer: 'pass' }, { rounds: NaN }, { rounds: -1 }, { rounds: 1.5 }]) assert.equal(nextStep({ ...ok, ...bad }).step, 'error');
  for (const testsReason of [undefined, '', ' ', '--report']) assert.equal(nextStep({ ...ok, weakened: ['a_test.gd: test_x removed'], testsReason }).step, 'error');
  assert.equal(nextStep({ ...ok, weakened: ['a_test.gd: test_x removed'], testsReason: 'the rule changed in #1' }).step, 'pass');
});
test('only logs may change after the review', () => {
  assert.deepEqual(lateChanges(['docs/devlog/2027-01-01-1-a.md', 'docs/automation/log/1-a.json']), []);
  assert.deepEqual(lateChanges(['docs/devlog/2027-01-01-1-a.md', 'game/src/a.gd', 'docs/specs/001.md']), ['game/src/a.gd', 'docs/specs/001.md']);
});
test('Claude can not take the human decision', () => {
  const run = (command) => verdict({ tool_name: 'Bash', tool_input: { command } }, { branch: 'feat/1-x', hasCommits: true });
  for (const c of ['gh pr edit 3 --remove-label needs-human', 'gh pr edit 3 --remove-label "needs-human"', 'gh pr edit 3 --remove-label "story, needs-human"', 'gh pr edit 3 --remove-label=needs-human', 'gh api repos/o/r/pulls/3/reviews -f event=APPROVE', 'gh api repos/o/r/pulls/3/reviews -f "event=APPROVE"', 'gh api -X DELETE repos/o/r/issues/3/labels/needs-human',
    'gh api -X "DELETE" repos/o/r/issues/3/labels/needs-human', 'gh api repos/o/r/pulls/3/reviews --input - <<< "{\\"event\\": \\"APPROVE\\"}"']) assert.ok(run(c), c);
  for (const c of ['gh pr edit 3 --add-label needs-human', 'gh pr edit 3 --remove-label story', 'git commit -m "fix: block --remove-label needs-human (#23)"', 'gh pr edit 3 --remove-label story --add-label needs-human', 'node tools/review.mjs 3 --qa PASS']) assert.equal(run(c), null, c);
});
test('weaker tests of the tools are noticed too', () => {
  const change = (patch, status = 'modified') => weakenedTests([{ path: 'tools/tests/a.test.mjs', status, patch }]).length;
  assert.equal(change("-test('a', () => {"), 1);
  assert.equal(change('-  for (const x of y) assert.equal(x, 1);'), 1);
  assert.equal(change('-x', 'removed'), 1);
  for (const skip of ["+test.skip('a', () => {", "+  t.skip('later');", "+test('b', { skip: true }, () => {"]) assert.equal(change(skip), 1, skip);
  assert.equal(change("+test('b', () => {\n+  assert.equal(1, 1);\n+});"), 0);
});
test('review.mjs records only what was really reviewed', () => {
  const root = mkdtempSync(join(tmpdir(), 'review-'));
  const git = (...args) => spawnSync('git', ['-c', 'user.name=t', '-c', 'user.email=t@example.test', ...args], { cwd: root, encoding: 'utf8' }).stdout.trim();
  const commit = (path, text) => { mkdirSync(join(root, path, '..'), { recursive: true }); writeFileSync(join(root, path), text); git('add', '-A'); git('commit', '-qm', 'x'); return git('rev-parse', 'HEAD'); };
  cpSync(join(ROOT, 'tools/lib'), join(root, 'tools/lib'), { recursive: true });
  cpSync(join(ROOT, 'tools/review.mjs'), join(root, 'tools/review.mjs'));
  // Never the real gh: prints each call.
  writeFileSync(join(root, 'tools/lib/gh.mjs'), `export const gh = (args, { input } = {}) => {
    if (args[1] === 'view') return { out: process.env.PR_VIEW };
    console.log('CALL ' + (args[1] === 'edit' ? args.slice(3).join(' ') : input));
    return { out: '' };
  };`);
  writeFileSync(join(root, '.gitignore'), '.qa/\n');
  mkdirSync(join(root, '.qa'));
  writeFileSync(join(root, '.qa/review.md'), 'looks fine');
  writeFileSync(join(root, '.qa/empty.md'), ' ');
  git('init', '-q');
  git('update-ref', 'refs/remotes/origin/main', commit('game/src/a.gd', 'a'));
  const reviewed = commit('game/src/a.gd', 'b');
  const run = (change = {}, view = {}) => {
    const o = { qa: 'PASS', reviewer: 'PASS', rounds: '0', report: '.qa/review.md', reviewed, ...change };
    const args = Object.entries(o).filter(([, v]) => v !== null).flatMap(([k, v]) => [`--${k}`, v]);
    const r = spawnSync(process.execPath, ['tools/review.mjs', '5', ...args], { cwd: root, encoding: 'utf8', env: { ...process.env, PR_VIEW: JSON.stringify({ headRefOid: git('rev-parse', 'HEAD'), state: 'OPEN', ...view }) } });
    return { ok: r.status === 0, out: r.stdout, err: r.stderr };
  };
  const refused = (why, ...args) => { const r = run(...args); assert.ok(!r.ok && !r.out.includes('CALL') && why.test(r.out) && !r.err, `${why}: ${r.out}${r.err}`); };
  const good = run();
  assert.ok(good.ok && good.out.includes(reviewed) && good.out.includes('"COMMENT"') && good.out.includes('auto-review: pass'), good.out + good.err);
  const stuck = run({ qa: 'FAIL', rounds: '3' });
  assert.match(stuck.out, /CALL --add-label needs-human\nCALL .*auto-review: fail/, 'the label comes before the review');
  refused(/fix the findings/, { qa: 'FAIL', rounds: '2' });
  for (const rounds of ['', 'x', null]) refused(/rounds/, { rounds });
  refused(/usage/, { report: null });
  refused(/report/, { report: '.qa/none.md' });
  refused(/report is empty/, { report: '.qa/empty.md' });
  refused(/reviewed/, { reviewed: 'abc1234' });
  refused(/MERGED/, {}, { state: 'MERGED' });
  refused(/the PR is at/, {}, { headRefOid: '1234567890' });
  commit('docs/devlog/2027-01-01-1-a.md', 'log');
  assert.ok(run().ok, 'a later log is fine');
  writeFileSync(join(root, 'left.txt'), 'x');
  refused(/local changes/);
  commit('left.txt', 'x');
  refused(/left\.txt/);
  git('update-ref', 'refs/remotes/origin/main', commit('game/tests/a_test.gd', 'func test_a() -> void:\n\tassert_int(1).is_equal(1)\n'));
  const weaker = commit('game/tests/a_test.gd', 'func test_a() -> void:\n\tpass\n');
  refused(/a_test\.gd/, { reviewed: weaker });
  const explained = run({ reviewed: weaker, 'tests-reason': 'the rule changed' });
  assert.ok(explained.ok && explained.out.includes('the rule changed'), explained.out + explained.err);
  rmSync(root, { recursive: true, force: true });
});
