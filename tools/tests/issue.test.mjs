import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { ROOT } from '../lib/common.mjs';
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
test('a badly named or renamed devlog does not count as documentation', () => {
  const good = { path: 'docs/devlog/2027-01-01-12-a.md', status: 'added' };
  assert.match(missingDocs([good, { path: 'docs/devlog/0-x.md', status: 'added' }]).join(), /0-x\.md/);
  assert.match(missingDocs([{ ...good, previous: 'docs/devlog/2027-01-01-12-b.md', status: 'renamed' }]).join(), /devlog.* is missing/);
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
test('gate.mjs posts a failure for an approved PR without an issue', () => {
  const run = (title) => {
    const pr = { title, labels: [], changed_files: 1, user: { login: 'a' }, head: { sha: 'abc' } };
    const answers = { pr, files: [{ filename: 'tools/gate.mjs', status: 'modified' }], reviews: [{ user: { login: 'b' }, state: 'APPROVED', commit_id: 'abc', author_association: 'COLLABORATOR' }] };
    const mock = `const a = ${JSON.stringify(answers)};
      globalThis.fetch = async (url, init = {}) => {
        if (init.method === 'POST') { console.log('POSTED ' + JSON.parse(init.body).state); return new Response('{}'); }
        if (url.includes('/issues/')) return url.endsWith('/7') ? new Response('{}') : new Response('', { status: 404 });
        const list = url.includes('/files') ? a.files : url.includes('/reviews') ? a.reviews : null;
        return new Response(JSON.stringify(list ? (/[?&]page=([2-9])/.test(url) ? [] : list) : a.pr));
      };`;
    const env = { ...process.env, GH_TOKEN: 'x', GITHUB_REPOSITORY: 'o/r', PR: '1', GITHUB_SERVER_URL: 'https://example.test', GITHUB_RUN_ID: '1', GITHUB_STEP_SUMMARY: '' };
    const result = spawnSync(process.execPath, ['--import', `data:text/javascript,${encodeURIComponent(mock)}`, join(ROOT, 'tools/gate.mjs')], { env, encoding: 'utf8' });
    return /POSTED (\w+)/.exec(result.stdout)?.[1] ?? result.stderr;
  };
  assert.equal(run('feat: a (#7)'), 'success');
  assert.equal(run('feat: a'), 'failure');
  assert.equal(run('feat: a (#8)'), 'failure');
});
