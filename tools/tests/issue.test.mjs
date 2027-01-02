import assert from 'node:assert/strict';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { docProblems, missingDocs } from '../lib/docs.mjs';
import { issueProblem } from '../lib/issue.mjs';
import { gateDecision } from '../lib/risk.mjs';

const issues = { 7: {}, 9: { pull_request: {} } };
const find = async (number) => issues[number] ?? null;

test('a PR title must name an existing issue', async () => {
  for (const title of ['feat: campfire menu (#7)', 'fix: follow-up of (#9) (#7)', 'feat: a (#7) ']) assert.equal(await issueProblem(title, find), null, title);
  for (const title of ['feat: campfire menu', 'feat: menu (#0)', 'feat: menu #7', 'feat: menu (#07)', 'feat: menu (#x)', 'feat: (#7) menu', '', undefined]) assert.match(await issueProblem(title, find), /title needs/, String(title));
  assert.match(await issueProblem('feat: a (#8)', find), /#8 is not an issue/);
  assert.match(await issueProblem('feat: a (#9)', find), /#9 is not an issue/, 'a pull request is not an issue');
});
test('an unreachable API is an error, not a missing issue', async () => {
  await assert.rejects(issueProblem('feat: a (#7)', async () => { throw new Error('500'); }), /500/);
});
test('new documents carry the issue number', () => {
  const added = (...paths) => paths.map((path) => ({ path, status: 'added' }));
  const code = 'game/src/a.gd';
  assert.deepEqual(missingDocs(added(code, 'docs/devlog/2027-01-01-12-a.md', 'docs/automation/log/12-a.json')), []);
  assert.equal(missingDocs(added(code, 'docs/devlog/2027-01-01-0-a.md', 'docs/automation/log/0-a.json')).length, 2);
  assert.equal(missingDocs(added('docs/devlog/2027-01-01-a.md')).length, 1);
  const good = added('docs/devlog/2027-01-01-12-a.md');
  assert.match(missingDocs([...good, ...added('docs/devlog/2027-01-01-0-b.md')]).join(), /0-b\.md/, 'a good file does not hide a bad one');
  assert.match(missingDocs([...good, ...added('docs/automation/log/0-b.json')]).join(), /0-b\.json/, 'also without game code');
  assert.match(missingDocs([...good, { path: 'docs/automation/log/0-c.json', previous: 'docs/automation/log/12-c.json', status: 'renamed' }]).join(), /0-c\.json/);
  assert.deepEqual(missingDocs([...good, { path: 'docs/devlog/2027-01-01-0-old.md', status: 'modified' }, ...added('docs/devlog/_new.md', 'docs/automation/log/README.md')]), [], 'old files and templates stay allowed');
});
test('a task log names the same issue as its file', () => {
  const root = mkdtempSync(join(tmpdir(), 'issue-'));
  const dir = join(root, 'docs/automation/log');
  mkdirSync(dir, { recursive: true });
  const log = { issue: 12, date: '2027-01-01', result: 'done', fix_rounds: 0, failures: [], ci_only_failures: [], slow_steps: [], repeated_manual_steps: [], human_corrections: [], rules_broken: [], skills_used: [] };
  const write = (name, issue) => writeFileSync(join(dir, name), JSON.stringify({ ...log, issue }));
  write('12-a.json', 12);
  write('0-old.json', 0);
  assert.deepEqual(docProblems(root), []);
  write('12-a.json', 0);
  assert.match(docProblems(root).join(), /12-a\.json: issue is 0/);
  rmSync(root, { recursive: true });
});
test('the gate needs an issue even when approved or low risk', () => {
  const low = { level: 'auto', reasons: [] };
  const high = { level: 'human', reasons: ['scene changed'] };
  const state = (risk, approved, noIssue) => gateDecision({ risk, approved, noIssue }).state;
  assert.equal(state(low, false, null), 'success');
  assert.equal(state(high, true, null), 'success');
  assert.equal(state(high, false, null), 'pending');
  for (const risk of [low, high]) for (const approved of [true, false]) assert.equal(state(risk, approved, 'no issue'), 'failure');
  assert.equal(gateDecision({ risk: high, approved: true, noIssue: 'no issue' }).description, 'no issue');
  assert.match(gateDecision({ risk: high, approved: false, noIssue: null }).description, /scene changed/);
});
