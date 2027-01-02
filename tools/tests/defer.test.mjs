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
test('logs without deferred bugs ask nothing', () => {
  assert.deepEqual(deferAll([log(74, bug('kész'))], { issue: () => assert.fail('asked'), comment: () => assert.fail('wrote') }), { problems: [], posted: [] });
});

// Node stands in for gh: "gh api …" runs the file "api" of the copy, "gh pr …" the file "pr". Both write down what they were asked.
function pullRequest(t, { state = 'OPEN', head } = {}) {
  const root = mkdtempSync(join(tmpdir(), 'defer-'));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  const g = (...a) => git(['-c', 'user.name=t', '-c', 'user.email=t@example.invalid', ...a], { cwd: root });
  cpSync(join(ROOT, 'tools'), join(root, 'tools'), { recursive: true });
  const rules = REQUIRED.map((context) => ({ context }));
  const fake = `const fs = require('fs'); const a = process.argv.slice(2);
    const input = a.includes('--input') ? fs.readFileSync(0, 'utf8') : '';
    fs.appendFileSync(process.env.ASKED, JSON.stringify([...a, input]) + '\\n');\n`;
  writeFileSync(join(root, 'api'), `${fake}const url = a.find((x) => x.startsWith('repos/'));
    if (url.includes('/rules/')) console.log(${JSON.stringify(JSON.stringify([{ type: 'required_status_checks', parameters: { required_status_checks: rules } }]))});
    else if (url.includes('/comments')) console.log(input ? '{}' : '[[]]');
    else console.log(JSON.stringify({ state: ${JSON.stringify(state.toLowerCase())} }));`);
  writeFileSync(join(root, 'pr'), `${fake}if (a[0] === 'view') console.log(JSON.stringify({ headRefOid: process.env.PR_HEAD }));`);
  g('init', '-q', '-b', 'main'); g('add', '.'); g('commit', '-qm', 'x'); g('update-ref', 'refs/remotes/origin/main', 'HEAD'); g('switch', '-qc', 'work');
  mkdirSync(join(root, 'docs/automation/log'), { recursive: true });
  const file = 'docs/automation/log/74-a.json';
  writeFileSync(join(root, file), JSON.stringify(log(74, bug('egy', 77))));
  g('add', '.'); g('commit', '-qm', 'y');
  const asked = join(tmpdir(), `asked-${root.split(/[\\/]/).pop()}.txt`);
  writeFileSync(asked, '');
  t.after(() => rmSync(asked, { force: true }));
  const run = (...args) => {
    const r = spawnSync(process.execPath, args, { cwd: root, encoding: 'utf8', env: { ...process.env, GH_BIN: process.execPath, ASKED: asked, PR_HEAD: head ?? g('rev-parse', 'HEAD').trim() } });
    const calls = readFileSync(asked, 'utf8').split('\n').filter(Boolean).map((l) => JSON.parse(l));
    return { ...r, comments: calls.filter((c) => c.includes('POST')), merges: calls.filter((c) => c[0] === 'merge'), order: calls.map((c) => (c.includes('POST') ? 'comment' : c[0])) };
  };
  return { run, file, root };
}
test('automerge writes the bugs first, then turns on the merge', (t) => {
  const r = pullRequest(t).run('tools/automerge.mjs', '5');
  assert.equal(r.status, 0, r.stdout + r.stderr);
  assert.match(r.stdout, /written to #77/);
  assert.match(r.comments[0].find((x) => x.startsWith('repos/')), /issues\/77\/comments$/);
  assert.match(JSON.parse(r.comments[0].at(-1)).body, /- \[ \] egy \(logic\)/);
  assert.deepEqual(r.order.slice(-2), ['comment', 'merge']);
});
test('automerge stays off for a closed target or another commit', (t) => {
  for (const [given, why] of [[{ state: 'CLOSED' }, /#77 is closed/], [{ head: 'abc' }, /run this on the branch/]]) {
    const r = pullRequest(t, given).run('tools/automerge.mjs', '5');
    assert.equal(r.status, 1);
    assert.match(r.stdout, why);
    assert.deepEqual([r.comments, r.merges], [[], []]);
  }
});
test('defer.mjs writes one log by hand and refuses a broken one', (t) => {
  const { run, file, root } = pullRequest(t);
  const r = run('tools/defer.mjs', file);
  assert.equal(r.status, 0, r.stdout + r.stderr);
  assert.equal(r.comments.length, 1);
  writeFileSync(join(root, file), '{}');
  assert.equal(run('tools/defer.mjs', file).status, 2);
  assert.equal(run('tools/defer.mjs').status, 2);
});
