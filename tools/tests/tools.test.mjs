import assert from 'node:assert/strict';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { test } from 'node:test';
import { verdict } from '../../.claude/hooks/guard.mjs';
import { automationStats, validateLog } from '../lib/automation.mjs';
import { git } from '../lib/common.mjs';
import { localChanges } from '../lib/diff.mjs';
import { docProblems, missingDocs } from '../lib/docs.mjs';
import { missingProtection, REQUIRED } from '../lib/gh.mjs';
import { classify, isApproved, weakenedTests } from '../lib/risk.mjs';

const src = (patch, extra = {}) => ({ path: 'game/src/a.gd', status: 'modified', patch, ...extra });
const spec = (patch, extra = {}) => ({ path: 'game/tests/a_test.gd', status: 'modified', patch, ...extra });
const level = (...files) => classify(files).level;

test('small code change with a new test merges automatically', () => {
  assert.equal(level(src('+\tx = 1'), spec('+func test_x() -> void:\n+\tassert_int(1).is_equal(1)')), 'auto');
});
test('everything outside the allowlist needs a human', () => {
  for (const path of ['.claude/settings.json', '.github/workflows/ci.yml', 'tools/risk.mjs', 'CLAUDE.md', 'README.md', 'game/project.godot', 'game/scenes/a.tscn',
    'game/src/a.tres', 'game/addons/x/a.gd', 'game/tools/a.gd', 'docs/story/bible.md', 'docs/specs/001.md', 'unknown.txt']) {
    assert.equal(level({ path, status: 'modified', patch: '+a' }), 'human', path);
  }
});
test('risky code changes need a human', () => {
  assert.equal(level(src('-@export var damage: float = 10.0\n+@export var damage: float = 99.0')), 'human');
  assert.equal(level(src('-const SPEED: float = 4.0')), 'human');
  assert.equal(level(src('-x', { status: 'removed' })), 'human');
  assert.equal(level(src(Array(401).fill('+x').join('\n'))), 'human');
  assert.equal(level(src(undefined)), 'human');
  assert.equal(level(src('+a', { status: 'renamed', previous: 'tools/a.gd' })), 'human');
  assert.equal(level(), 'human');
  assert.equal(classify([src('+a')], ['needs-human']).level, 'human');
});
test('weakened tests are detected', () => {
  assert.equal(weakenedTests([spec('-func test_a() -> void:')]).length, 1);
  assert.equal(weakenedTests([spec('-\tassert_int(a).is_equal(1)\n+\tassert_int(a).is_equal(2)')]).length, 1);
  assert.equal(weakenedTests([spec('+func test_a(do_skip := true) -> void:')]).length, 1);
  assert.equal(weakenedTests([spec('-x', { status: 'removed' })]).length, 1);
  assert.equal(weakenedTests([{ path: 'game/src/a_test.gd', previous: 'game/tests/a_test.gd', status: 'renamed', patch: '' }]).length, 1);
  assert.equal(weakenedTests([spec('+func test_b() -> void:\n+\tassert_int(1).is_equal(1)')]).length, 0);
});
test('only a fresh approval by the other developer counts', () => {
  const r = (login, state, commit_id = 'new', author_association = 'COLLABORATOR') => ({ user: { login, type: 'User' }, state, commit_id, author_association });
  assert.equal(isApproved([r('b', 'APPROVED')], 'a', 'new'), true);
  assert.equal(isApproved([r('a', 'APPROVED')], 'a', 'new'), false);
  assert.equal(isApproved([r('b', 'APPROVED', 'old')], 'a', 'new'), false);
  assert.equal(isApproved([r('b', 'APPROVED', 'new', 'NONE')], 'a', 'new'), false);
  assert.equal(isApproved([r('b', 'APPROVED'), r('b', 'CHANGES_REQUESTED')], 'a', 'new'), false);
  assert.equal(isApproved([r('b', 'APPROVED'), r('b', 'COMMENTED')], 'a', 'new'), true);
});
test('guard blocks forbidden commands and allows normal ones', () => {
  const run = (command, branch = 'feat/1-x', hasCommits = true) => verdict({ tool_name: 'Bash', tool_input: { command } }, { branch, hasCommits });
  for (const c of ['gh pr merge 3 --squash', 'gh pr review 3 --approve', 'git push --force', 'git push -f origin x', 'git push origin main', 'git push origin HEAD:main', 'git commit --no-verify -m x', 'git push origin +x']) assert.ok(run(c), c);
  for (const c of ['git push -u origin feat/1-x', 'git push --force-with-lease', 'git commit -m "never git push --force to main"', 'gh pr view 3', 'git log main']) assert.equal(run(c), null, c);
  assert.equal(run('git push -u origin feat/1-x\ngh api x -f a=b'), null);
  assert.ok(run('git push \\\n  --force'));
  assert.ok(run('git status\ngit push -f origin x'));
  assert.equal(run('git push -q -u origin feat/1-x', 'main'), null);
  for (const c of ['git push', 'git push origin', 'git push -u origin HEAD', 'git push origin main']) assert.ok(run(c, 'main'), c);
  assert.ok(run('git commit -m x', 'main'));
  assert.equal(run('git commit -m x', 'main', false), null);
  assert.equal(run('git switch -c feat/2-y && git commit -m x', 'main'), null);
  const edit = (file_path) => verdict({ tool_name: 'Edit', tool_input: { file_path } }, {});
  assert.ok(edit('C:\\r\\game\\addons\\gdUnit4\\plugin.gd'));
  assert.equal(edit('C:\\r\\game\\src\\a.gd'), null);
});

function repo(files) {
  const root = mkdtempSync(join(tmpdir(), 'tools-'));
  for (const [path, text] of Object.entries(files)) { mkdirSync(dirname(join(root, path)), { recursive: true }); writeFileSync(join(root, path), text); }
  return root;
}
const log = { issue: 1, date: '2027-01-01', result: 'done', fix_rounds: 1, failures: [{ cause: 'logic', what: 'x' }], ci_only_failures: [], slow_steps: [], repeated_manual_steps: [], human_corrections: [], rules_broken: [], skills_used: [] };

test('document problems are found', () => {
  const root = repo({
    'docs/story/script/ch01.md': '## CH01-S01 Kapu\n', 'docs/story/script/ch02.md': '## CH01-S01 Dupla\n',
    'docs/specs/001.md': 'CH09-S09 és [x](nincs.md), `CH08-S08` csak példa', 'docs/automation/log/1-a.json': '{"issue":1}',
  });
  const p = docProblems(root).join('\n');
  for (const s of ['already defined', 'unknown scene CH09-S09', 'broken link nincs.md', '1-a.json']) assert.match(p, new RegExp(s));
  assert.doesNotMatch(p, /CH08/);
  rmSync(root, { recursive: true });
});
test('an unfilled devlog is rejected', () => {
  const root = repo({
    'docs/devlog/2027-01-01-1-a.md': '# A\nDátum: YYYY-MM-DD\n\n**Mi:** kész\n\n**Miért így:**\n\n**QA:**\n- lista\n\n**Hiányok:**\n',
    'docs/devlog/2027-01-01-2-b.md': '# B\n\n**Mi:** kész\n\n**Lista:**\n- egy\n',
  });
  const p = docProblems(root);
  assert.deepEqual(p.map((x) => x.split(': ')[1]), ['empty section "Miért így"', 'empty section "Hiányok"', 'date is not filled in']);
  rmSync(root, { recursive: true });
});
test('a PR must be documented', () => {
  const code = { path: 'game/src/a.gd', status: 'added' };
  assert.equal(missingDocs([code]).length, 2);
  assert.equal(missingDocs([code, { path: 'docs/devlog/2027-01-01-1-a.md', status: 'added' }, { path: 'docs/automation/log/1-a.json', status: 'added' }]).length, 0);
  assert.equal(missingDocs([{ path: 'docs/devlog/2027-01-01-1-a.md', status: 'modified' }]).length, 1);
});
test('optimize counter starts again after a report', () => {
  const files = Object.fromEntries(Array.from({ length: 10 }, (_, i) => [`docs/automation/log/${i}-a.json`, JSON.stringify(log)]));
  const root = repo(files);
  assert.equal(automationStats(root).due, true);
  mkdirSync(join(root, 'docs/automation/optimize'));
  writeFileSync(join(root, 'docs/automation/optimize/2027-01-01.md'), 'Naplók: 0-a.json, 1-a.json');
  assert.equal(automationStats(root).sinceLast, 8);
  rmSync(root, { recursive: true });
  assert.deepEqual(validateLog(log), []);
  assert.equal(validateLog({ ...log, fix_rounds: 4 }).length, 1);
});
test('local diff sees renames, deletions and new files', () => {
  const root = repo({ 'a.gd': 'one\ntwo\nthree\nfour\n', 'b.gd': 'b\n' });
  const g = (...a) => git(['-c', 'user.name=t', '-c', 'user.email=t@example.invalid', ...a], { cwd: root });
  g('init', '-q', '-b', 'main'); g('add', '.'); g('commit', '-qm', 'x'); g('mv', 'a.gd', 'c.gd'); g('rm', '-q', 'b.gd');
  writeFileSync(join(root, 'új.gd'), 'n\n');
  const by = Object.fromEntries(localChanges('main', root).map((f) => [f.path, f]));
  assert.equal(by['c.gd'].previous, 'a.gd');
  assert.equal(by['b.gd'].status, 'removed');
  assert.match(by['új.gd'].patch, /^\+n/);
  rmSync(root, { recursive: true });
});
test('auto-merge requires every check to be enforced', () => {
  const rule = (names) => [{ type: 'required_status_checks', parameters: { required_status_checks: names.map((context) => ({ context })) } }];
  assert.deepEqual(missingProtection(rule(REQUIRED)), []);
  assert.deepEqual(missingProtection(rule(['game-tests'])), ['repo-checks', 'human-gate']);
  assert.deepEqual(missingProtection([]), REQUIRED);
});
