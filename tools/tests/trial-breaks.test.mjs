import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { cpSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { trialBreakSummary, validateLog } from '../lib/automation.mjs';
import { git, ROOT } from '../lib/common.mjs';
import { missingTrialBreaks } from '../lib/docs.mjs';

const log = { issue: 12, date: '2027-01-01', result: 'done', fix_rounds: 0, failures: [], ci_only_failures: [], slow_steps: [], repeated_manual_steps: [], human_corrections: [], rules_broken: [], skills_used: [] };
const why = 'csak a kép változott, erre nincs géppel írható teszt';

test('the result of the trial breaks is numbers or a reason', () => {
  for (const good of [{ total: 12, missed: 3 }, { total: 1, missed: 1 }, { total: 5, missed: 0 }, why]) assert.deepEqual(validateLog({ ...log, trial_breaks: good }), [], JSON.stringify(good));
  for (const bad of [{ total: 0, missed: 0 }, { total: 2, missed: 3 }, { total: 2, missed: -1 }, { total: 2 }, { total: 1.5, missed: 1 }, { total: 2, missed: 0.5 }, { total: '2', missed: 0 }, '', 'nem volt', '               ', null, 7, [], true]) {
    assert.match(validateLog({ ...log, trial_breaks: bad }).join(), /trial_breaks/, JSON.stringify(bad));
  }
});
test('an old log without trial breaks stays valid', () => assert.deepEqual(validateLog(log), []));

const added = (path) => ({ path, status: 'added' });
const logFile = added('docs/automation/log/12-a.json');
test('game code needs the result in its new log', () => {
  for (const status of ['added', 'modified', 'removed', 'renamed']) assert.match(missingTrialBreaks([{ path: 'game/src/a.gd', status }, logFile], () => log).join(), /12-a\.json.*trial_breaks/, status);
  assert.deepEqual(missingTrialBreaks([added('game/src/a.gd'), logFile], () => ({ ...log, trial_breaks: why })), []);
});
test('code moved out of game/src counts too', () => {
  assert.equal(missingTrialBreaks([{ path: 'game/old/a.gd', previous: 'game/src/a.gd', status: 'renamed' }, logFile], () => log).length, 1);
});
test('other changes and old logs need nothing', () => {
  assert.deepEqual(missingTrialBreaks([added('tools/a.mjs'), added('game/scenes/a.tscn'), logFile], () => log), []);
  assert.deepEqual(missingTrialBreaks([added('game/src/a.gd'), { ...logFile, status: 'modified' }], () => log), []);
});
test('one good log does not hide another', () => {
  const read = (path) => (path.includes('13-') ? log : { ...log, trial_breaks: why });
  assert.match(missingTrialBreaks([added('game/src/a.gd'), logFile, added('docs/automation/log/13-b.json')], read).join(), /13-b/);
});
test('the summary adds up and names logs without a result', () => {
  const text = trialBreakSummary([{ ...log, file: '1-a.json', trial_breaks: { total: 10, missed: 2 } }, { ...log, file: '2-b.json', trial_breaks: { total: 5, missed: 1 } }, { ...log, file: '3-c.json', trial_breaks: why }, { ...log, file: '4-d.json' }]);
  assert.match(text, /15 in 2 logs, 3 missed at first/);
  assert.match(text, /3-c\.json: csak a kép/);
  assert.match(text, /not recorded: 4-d\.json$/m);
});
test('check-docs --base refuses the pull request', () => {
  const root = mkdtempSync(join(tmpdir(), 'trial-'));
  const put = (path, text) => { mkdirSync(join(root, path, '..'), { recursive: true }); writeFileSync(join(root, path), text); };
  const g = (...a) => git(['-c', 'user.name=t', '-c', 'user.email=t@example.invalid', ...a], { cwd: root });
  cpSync(join(ROOT, 'tools'), join(root, 'tools'), { recursive: true });
  g('init', '-q', '-b', 'main'); g('add', '.'); g('commit', '-qm', 'x'); g('switch', '-qc', 'work');
  put('game/src/a.gd', 'extends Node\n');
  put('docs/devlog/2027-01-01-12-a.md', '# A (#12)\nDátum: 2027-01-01\n\n**Mi:** kész\n\n## Patch notes\n- Internal: A thing. (#12)\n');
  const run = (extra) => {
    put('docs/automation/log/12-a.json', JSON.stringify({ ...log, ...extra }));
    return spawnSync(process.execPath, ['tools/check-docs.mjs', '--base', 'main'], { cwd: root, encoding: 'utf8' });
  };
  const bad = run({});
  assert.equal(bad.status, 1, bad.stdout);
  assert.match(bad.stdout, /12-a\.json.*trial_breaks.*"total".*"missed"/);
  const good = run({ trial_breaks: { total: 4, missed: 1 } });
  assert.equal(good.status, 0, good.stdout);
  // A log that cannot be read is reported, not a crash.
  for (const broken of ['{', 'null']) {
    put('docs/automation/log/12-a.json', broken);
    const r = spawnSync(process.execPath, ['tools/check-docs.mjs', '--base', 'main'], { cwd: root, encoding: 'utf8' });
    assert.equal(r.status, 1);
    assert.match(r.stdout, /^RESULT: FAIL[^]*12-a\.json/, broken + r.stderr);
  }
  put('docs/automation/log/12-a.json', JSON.stringify({ ...log, trial_breaks: { total: 4, missed: 1 } }));
  put('docs/automation/log/13-b.json', JSON.stringify({ ...log, issue: 13 }));
  const stats = spawnSync(process.execPath, ['tools/automation-stats.mjs'], { cwd: root, encoding: 'utf8' });
  assert.match(stats.stdout, /trial breaks: 4 in 1 logs, 1 missed at first[^]*not recorded: 13-b\.json/);
  rmSync(root, { recursive: true, force: true });
});
test('the example in the log guide is valid and complete', () => {
  const sample = JSON.parse(readFileSync(join(ROOT, 'docs/automation/log/README.md'), 'utf8').match(/```json\n([^]*?)```/)[1]);
  assert.deepEqual(validateLog(sample), []);
  assert.ok('trial_breaks' in sample);
});
