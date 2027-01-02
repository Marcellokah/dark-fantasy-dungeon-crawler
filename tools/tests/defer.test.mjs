import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { cpSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { validateLog } from '../lib/automation.mjs';
import { git, ROOT } from '../lib/common.mjs';
import { deferAll, deferComment, deferredByIssue, markerOf } from '../lib/defer.mjs';
import { REQUIRED } from '../lib/gh.mjs';

const bug = (what, deferred_to) => ({ cause: 'logic', what, ...(deferred_to === undefined ? {} : { deferred_to }) });
const log = (issue, ...failures) => ({ issue, date: '2027-01-01', result: 'done', fix_rounds: 0, failures, ci_only_failures: [], slow_steps: [], repeated_manual_steps: [], human_corrections: [], rules_broken: [], skills_used: [] });
/** Issues in memory. */
function tracker(issues) {
  const posts = [];
  return { posts, issue: (n) => issues[n] ?? null, comment: (n, body) => { posts.push([n, body]); issues[n].comments.push(body); } };
}
const open = () => ({ state: 'OPEN', comments: [] });

test('deferred_to must be another issue', () => {
  assert.deepEqual(validateLog(log(74, bug('a', 77), bug('b'))), []);
  for (const wrong of [0, -1, 1.5, '77', null, 74]) assert.match(validateLog(log(74, bug('a', wrong))).join(), /deferred_to/, String(wrong));
});
test('bugs are grouped by target, the rest is left out', () => {
  const by = deferredByIssue(log(74, bug('egy', 77), bug('kész'), bug('két\n  sor', 77), bug('más', 78)));
  assert.deepEqual([...by], [[77, ['- [ ] egy (logic)', '- [ ] két sor (logic)']], [78, ['- [ ] más (logic)']]]);
});
test('a second run writes nothing, a new bug only itself', () => {
  const t = tracker({ 77: open() });
  assert.deepEqual(deferAll([log(74, bug('egy', 77))], t), { problems: [], posted: [77] });
  assert.match(t.posts[0][1], /#74[^]*- \[ \] egy \(logic\)/);
  assert.deepEqual(deferAll([log(74, bug('egy', 77))], t).posted, []);
  assert.deepEqual(deferAll([log(74, bug('egy', 77), bug('két', 77))], t).posted, [77]);
  assert.equal(t.posts.length, 2);
  assert.doesNotMatch(t.posts[1][1], /egy/);
});
test('ticked boxes, other line ends and other origins are told apart', () => {
  const line = '- [ ] egy (logic)';
  assert.equal(deferComment(74, [line], [`${markerOf(74)}\r\nx\r\n- [x] egy (logic)\r\n`]), null);
  assert.match(deferComment(74, [line], [line, `${markerOf(7)}\n${line}`]), /egy/, 'only our own comment counts');
});
test('a missing or closed target stops everything before the first comment', () => {
  const t = tracker({ 77: open(), 78: { state: 'CLOSED', comments: [] } });
  const r = deferAll([log(74, bug('egy', 77), bug('két', 78), bug('három', 79))], t);
  assert.match(r.problems.join(), /#78 is closed.*#74.*#79 is not an issue/);
  assert.deepEqual([r.posted, t.posts], [[], []]);
});
test('a closed target is fine when everything is already there', () => {
  const t = tracker({ 77: open() });
  deferAll([log(74, bug('egy', 77))], t);
  const closed = { ...t, issue: (n) => ({ ...t.issue(n), state: 'CLOSED' }) };
  assert.deepEqual(deferAll([log(74, bug('egy', 77))], closed), { problems: [], posted: [] });
  assert.match(deferAll([log(74, bug('egy', 77), bug('két', 77))], closed).problems.join(), /#77 is closed/);
  assert.equal(t.posts.length, 1);
});
test('the same log twice in one run writes once', () => {
  const t = tracker({ 77: open() });
  deferAll([log(74, bug('egy', 77)), log(74, bug('egy', 77), bug('két', 77))], t);
  assert.equal(t.posts.flatMap(([, body]) => body.match(/- \[ \] egy/g) ?? []).length, 1);
  assert.equal(t.posts.flatMap(([, body]) => body.match(/- \[ \] két/g) ?? []).length, 1);
});
test('a log with a mistake is refused before anything is asked', () => {
  const never = { issue: () => assert.fail('asked'), comment: () => assert.fail('wrote') };
  for (const bad of [log(77, bug('a', 77)), log(74, { what: 'a', deferred_to: 77 }), { ...log(74, bug('a', 77)), failures: 'x' }, null]) assert.match(deferAll([bad], never).problems.join(), /log of #/);
});
test('logs without deferred bugs ask nothing', () => {
  assert.deepEqual(deferAll([log(74, bug('kész'))], { issue: () => assert.fail('asked'), comment: () => assert.fail('wrote') }), { problems: [], posted: [] });
});

// Node stands in for gh: "gh api …" runs the file "api" of the copy, "gh pr …" the file "pr". Comments are kept in a file
// and come back on two pages, so a second run sees what the first one wrote.
function pullRequest(t, { issue = { state: 'open' }, status = 0, pr = {}, comments = [] } = {}) {
  const root = mkdtempSync(join(tmpdir(), 'defer-'));
  const memory = mkdtempSync(join(tmpdir(), 'defer-gh-'));
  t.after(() => [root, memory].forEach((dir) => rmSync(dir, { recursive: true, force: true })));
  const g = (...a) => git(['-c', 'user.name=t', '-c', 'user.email=t@example.invalid', ...a], { cwd: root });
  const asked = join(memory, 'asked');
  const kept = join(memory, 'comments');
  writeFileSync(asked, '');
  writeFileSync(kept, JSON.stringify(comments));
  cpSync(join(ROOT, 'tools'), join(root, 'tools'), { recursive: true });
  const rules = [{ type: 'required_status_checks', parameters: { required_status_checks: REQUIRED.map((context) => ({ context })) } }];
  const fake = `const fs = require('fs'); const a = process.argv.slice(2);
    const input = a.includes('--input') ? fs.readFileSync(0, 'utf8') : '';
    fs.appendFileSync(${JSON.stringify(asked)}, JSON.stringify([...a, input]) + '\\n');
    const kept = ${JSON.stringify(kept)};\n`;
  writeFileSync(join(root, 'api'), `${fake}const url = a.find((x) => x.startsWith('repos/'));
    const all = JSON.parse(fs.readFileSync(kept, 'utf8'));
    if (url.includes('/rules/')) console.log(${JSON.stringify(JSON.stringify(rules))});
    else if (${status}) { console.error('gh: no luck (HTTP ${status})'); process.exit(1); }
    else if (!url.includes('/comments')) console.log(${JSON.stringify(JSON.stringify(issue))});
    else if (input) { fs.writeFileSync(kept, JSON.stringify([...all, { ...JSON.parse(input), author_association: 'OWNER' }])); console.log('{}'); }
    else console.log(JSON.stringify([[{ body: null, author_association: 'OWNER' }], all]));`);
  writeFileSync(join(root, 'pr'), `${fake}if (a[0] === 'view') console.log(process.env.PR);`);
  const old = 'docs/automation/log/70-old.json';
  mkdirSync(join(root, 'docs/automation/log'), { recursive: true });
  writeFileSync(join(root, old), JSON.stringify(log(70)));
  g('init', '-q', '-b', 'main'); g('add', '.'); g('commit', '-qm', 'x'); g('update-ref', 'refs/remotes/origin/main', 'HEAD'); g('switch', '-qc', 'work');
  const file = 'docs/automation/log/74-a.json';
  const commit = (content) => { writeFileSync(join(root, file), JSON.stringify(content)); g('add', '-A'); g('commit', '-qm', 'y'); };
  commit(log(74, bug('egy', 77)));
  const run = (...args) => {
    writeFileSync(asked, '');
    const view = JSON.stringify({ headRefOid: g('rev-parse', 'HEAD').trim(), state: 'OPEN', ...pr });
    const r = spawnSync(process.execPath, args, { cwd: root, encoding: 'utf8', env: { ...process.env, GH_BIN: process.execPath, PR: view } });
    const calls = readFileSync(asked, 'utf8').split('\n').filter(Boolean).map((l) => JSON.parse(l));
    return { ...r, comments: calls.filter((c) => c.includes('POST')), merges: calls.filter((c) => c[0] === 'merge'), order: calls.map((c) => (c.includes('POST') ? 'comment' : c[0])) };
  };
  return { run, file, root, old, commit };
}
const merge = ['tools/automerge.mjs', '5'];
const nothingDone = (r, why) => {
  assert.equal(r.status, 1, r.stdout + r.stderr);
  assert.match(r.stdout, why);
  assert.deepEqual([r.comments, r.merges], [[], []]);
};

test('automerge writes the bugs first, then turns on the merge', (t) => {
  const r = pullRequest(t).run(...merge);
  assert.equal(r.status, 0, r.stdout + r.stderr);
  assert.match(r.stdout, /written to #77/);
  assert.match(r.comments[0].find((x) => x.startsWith('repos/')), /issues\/77\/comments$/);
  assert.match(JSON.parse(r.comments[0].at(-1)).body, /- \[ \] egy \(logic\)/);
  assert.deepEqual(r.order.slice(-2), ['comment', 'merge']);
});
test('automerge does nothing when something is wrong', (t) => {
  nothingDone(pullRequest(t, { issue: { state: 'closed' } }).run(...merge), /#77 is closed/);
  nothingDone(pullRequest(t, { pr: { headRefOid: 'abc' } }).run(...merge), /on the branch of the PR/);
  nothingDone(pullRequest(t, { pr: { state: 'CLOSED' } }).run(...merge), /PR 5 is CLOSED/);
  const dirty = pullRequest(t);
  writeFileSync(join(dirty.root, 'new.txt'), 'x');
  nothingDone(dirty.run(...merge), /committed and pushed/);
  const wrong = pullRequest(t);
  wrong.commit(log(74, bug('egy', 74)));
  nothingDone(wrong.run(...merge), /log of #74: .*deferred_to/);
});
test('automerge passes over a deleted log', (t) => {
  const p = pullRequest(t);
  rmSync(join(p.root, p.old));
  // Different enough, or git would call it a rename of the deleted one.
  p.commit({ ...log(74), slow_steps: ['lassú lépés '.repeat(100)] });
  assert.match(git(['diff', '--name-status', '-M', 'origin/main'], { cwd: p.root }), /^D\t.*70-old/m);
  const r = p.run(...merge);
  assert.equal(r.status, 0, r.stdout + r.stderr);
  assert.deepEqual([r.comments.length, r.merges.length], [0, 1]);
});
test('defer.mjs run twice writes once', (t) => {
  const { run, file } = pullRequest(t);
  assert.equal(run('tools/defer.mjs', file).comments.length, 1);
  const again = run('tools/defer.mjs', file);
  assert.equal(again.status, 0, again.stdout + again.stderr);
  assert.match(again.stdout, /nothing new/);
  assert.equal(again.comments.length, 0);
});
test('a comment of a stranger does not count', (t) => {
  const { run, file } = pullRequest(t, { comments: [{ body: `${markerOf(74)}\n- [ ] egy (logic)`, author_association: 'NONE' }] });
  assert.equal(run('tools/defer.mjs', file).comments.length, 1);
});
test('defer.mjs names a target that is missing, closed or a pull request', (t) => {
  for (const [given, why] of [[{ status: 404 }, /#77 is not an issue/], [{ status: 410 }, /#77 is not an issue/], [{ issue: { state: 'open', pull_request: {} } }, /#77 is not an issue/], [{ issue: { state: 'closed' } }, /#77 is closed/]]) {
    const { run, file } = pullRequest(t, given);
    nothingDone(run('tools/defer.mjs', file), why);
  }
});
test('a failing GitHub is not a missing issue', (t) => {
  const { run, file } = pullRequest(t, { status: 500 });
  const r = run('tools/defer.mjs', file);
  assert.notEqual(r.status, 0);
  assert.match(r.stderr, /HTTP 500/);
  assert.doesNotMatch(r.stdout, /not an issue/);
});
test('defer.mjs refuses a broken log and a missing name', (t) => {
  const { run, file, root } = pullRequest(t);
  writeFileSync(join(root, file), '{');
  assert.equal(run('tools/defer.mjs', file).status, 2);
  assert.equal(run('tools/defer.mjs').status, 2);
});
