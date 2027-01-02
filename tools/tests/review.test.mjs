import assert from 'node:assert/strict';
import { test } from 'node:test';
import { verdict } from '../../.claude/hooks/guard.mjs';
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
  assert.equal(gate([auto('fail', 'new'), human('b', 'APPROVED', 'old')]).state, 'pending');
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
    assert.equal(nextStep({ ...ok, ...failed, rounds: 1, stuck: true }).step, 'human');
  }
});
test('incomplete or unexplained results are refused', () => {
  const ok = { qa: 'PASS', reviewer: 'PASS', rounds: 0 };
  for (const bad of [{ qa: undefined }, { reviewer: 'pass' }, { rounds: NaN }, { rounds: -1 }, { rounds: 1.5 }]) assert.equal(nextStep({ ...ok, ...bad }).step, 'error');
  assert.equal(nextStep({ ...ok, weakened: ['a_test.gd: test_x removed'] }).step, 'error');
  assert.equal(nextStep({ ...ok, weakened: ['a_test.gd: test_x removed'], testsReason: 'the rule changed in #1' }).step, 'pass');
});
test('only logs may change after the review', () => {
  assert.deepEqual(lateChanges(['docs/devlog/2027-01-01-1-a.md', 'docs/automation/log/1-a.json']), []);
  assert.deepEqual(lateChanges(['docs/devlog/2027-01-01-1-a.md', 'game/src/a.gd', 'docs/specs/001.md']), ['game/src/a.gd', 'docs/specs/001.md']);
});
test('Claude can not take the human decision', () => {
  const run = (command) => verdict({ tool_name: 'Bash', tool_input: { command } }, { branch: 'feat/1-x', hasCommits: true });
  for (const c of ['gh pr edit 3 --remove-label needs-human', 'gh pr edit 3 --remove-label "needs-human"', 'gh api repos/o/r/pulls/3/reviews -f event=APPROVE', 'gh api repos/o/r/pulls/3/reviews -f "event=APPROVE"', 'gh api -X DELETE repos/o/r/issues/3/labels/needs-human']) assert.ok(run(c), c);
  for (const c of ['gh pr edit 3 --add-label needs-human', 'gh pr edit 3 --remove-label story', 'node tools/review.mjs 3 --qa PASS']) assert.equal(run(c), null, c);
});
