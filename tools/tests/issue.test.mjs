import assert from 'node:assert/strict';
import { test } from 'node:test';
import { missingDocs } from '../lib/docs.mjs';
import { issueProblem } from '../lib/issue.mjs';

const issues = { 7: {}, 9: { pull_request: {} } };
const find = async (number) => issues[number] ?? null;

test('a PR title must name an existing issue', async () => {
  for (const title of ['feat: campfire menu (#7)', 'fix: a (#7) (#9)', 'fix: (#9) a (#7)']) assert.equal(await issueProblem(title, find), null, title);
  for (const title of ['feat: campfire menu', 'feat: menu (#0)', 'feat: menu #7', 'feat: menu (#07)', 'feat: menu (#x)', '', undefined]) assert.match(await issueProblem(title, find), /title needs/, String(title));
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
});
