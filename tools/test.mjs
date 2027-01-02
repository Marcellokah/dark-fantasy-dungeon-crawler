#!/usr/bin/env node
// Full game test run: import, then the resource check and every test file side by side
// (each file in its own Godot process with its own user:// folder, at most 8 at once).
// --suite res://tests/<file or folder>, --jobs <n> fewer at once, --no-import when nothing was added.
// Exit 0 only when everything ran and passed.
import { existsSync, mkdtempSync, readdirSync, rmSync } from 'node:fs';
import { availableParallelism, tmpdir } from 'node:os';
import { join } from 'node:path';
import { GAME, importOnce, option, runGodot, runWithOwnUserData } from './lib/common.mjs';

const suite = option('suite', 'res://tests');
const jobs = Number(option('jobs', Math.max(1, Math.min(8, Math.floor(availableParallelism() / 2)))));
if (!Number.isInteger(jobs) || jobs < 1) { console.log('RESULT: FAIL - --jobs must be a positive whole number'); process.exit(2); }
const problems = [];
const started = Date.now();

// Without a finished import nothing below can be trusted, so stop here.
let importRun = { code: 0, out: '' };
try {
  if (process.argv.includes('--no-import')) await importOnce();
  else importRun = await runGodot(['--headless', '--path', GAME, '--import']);
} catch (e) { importRun = { code: 1, out: e.message }; }
if (importRun.code !== 0) {
  console.log(importRun.out.trim().slice(-4000));
  console.log(`RESULT: FAIL - import failed (exit ${importRun.code}${importRun.timedOut ? ', timeout' : ''})`);
  process.exit(1);
}

rmSync(join(GAME, 'reports'), { recursive: true, force: true });
const testFiles = suite.endsWith('.gd') ? [suite] : readdirSync(join(GAME, suite.replace('res://', '')), { recursive: true })
  .map((f) => f.replaceAll('\\', '/')).filter((f) => f.endsWith('_test.gd')).sort().map((f) => `${suite}/${f}`);
// Two runs at once (another worktree, a broken copy) must not share saves and settings.
const userData = mkdtempSync(join(tmpdir(), 'game-tests-'));
async function runTests() {
  const results = [];
  const queue = testFiles.map((file, i) => [file, i]);
  const worker = async () => {
    for (let job = queue.shift(); job; job = queue.shift()) {
      const [file, i] = job;
      results[i] = { file, ...await runWithOwnUserData(['--headless', '--path', GAME, '-s', 'res://addons/gdUnit4/bin/GdUnitCmdTool.gd',
        '--ignoreHeadlessMode', '-c', '-a', file, '-rd', `res://reports/${i}`], join(userData, String(i)), { timeoutMs: 300_000 }) };
    }
  };
  await Promise.all(Array.from({ length: jobs }, worker));
  return results;
}
const [check, units] = await Promise.all([
  runGodot(['--headless', '--path', GAME, '-s', 'res://tools/check_resources.gd']),
  runTests(),
]);
rmSync(userData, { recursive: true, force: true, maxRetries: 5 });

const errorLines = (text) => text.split(/\r?\n/).filter((l) => /SCRIPT ERROR|Parse Error|^ERROR:|BROKEN res|FAILED|^\s+at: /.test(l)).slice(0, 40);

const checked = check.out.match(/CHECKED (\d+) BROKEN (\d+)/);
if (check.code !== 0 || !checked) problems.push(`resource check failed (exit ${check.code})`);

const sum = [0, 0, 0, 0, 0, 0];
for (const unit of units) {
  const m = unit.out.match(/Overall Summary:\s*(\d+) test cases \| (\d+) errors \| (\d+) failures \| (\d+) flaky \| (\d+) skipped \| (\d+) orphans/);
  unit.failed = unit.code !== 0 || !m || Number(m[1]) === 0;
  if (!m) problems.push(`${unit.file} did not finish (exit ${unit.code}${unit.timedOut ? ', timeout' : ''})`);
  else {
    m.slice(1).forEach((n, k) => { sum[k] += Number(n); });
    if (Number(m[1]) === 0) problems.push(`${unit.file} contains no tests`);
    if (m.slice(2).some((n) => Number(n) > 0)) unit.failed = true;
  }
}
const [total, errors, failures, flaky, skipped, orphans] = sum;
console.log(`tests: ${total} in ${units.length} files, errors: ${errors}, failures: ${failures}, flaky: ${flaky}, skipped: ${skipped}, orphans: ${orphans}`);
if (total === 0) problems.push('no tests were found');
if (errors || failures) problems.push(`${errors + failures} test(s) failed`);
if (flaky) problems.push(`${flaky} flaky test(s)`);
if (skipped) problems.push(`${skipped} skipped test(s)`);
if (orphans) problems.push(`${orphans} orphan node(s): something is not freed`);
if (!problems.length && units.some((u) => u.failed)) problems.push('GdUnit4 reported an error');
if (checked) console.log(`resources: ${checked[1]} checked, ${checked[2]} broken`);

if (problems.length) {
  console.log([...errorLines(importRun.out), ...errorLines(check.out)].join('\n'));
  for (const unit of units.filter((u) => u.failed)) {
    const at = unit.out.indexOf('Run Test Suite');
    console.log(unit.out.slice(at < 0 ? -4000 : at).split(/\r?\n/).filter((l) => l.trim() && !/PASSED|STARTED/.test(l)).slice(0, 120).join('\n'));
  }
}
console.log(`time: ${((Date.now() - started) / 1000).toFixed(1)}s`);
if (existsSync(join(GAME, 'reports'))) console.log('report: game/reports/');
console.log(problems.length ? `RESULT: FAIL - ${problems.join('; ')}` : 'RESULT: PASS');
process.exit(problems.length ? 1 : 0);
