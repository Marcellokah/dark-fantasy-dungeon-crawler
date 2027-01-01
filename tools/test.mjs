#!/usr/bin/env node
// Full game test run: import, then resource check and GdUnit4 side by side.
// Exit 0 only when everything ran and passed.
import { existsSync, rmSync } from 'node:fs';
import { join } from 'node:path';
import { GAME, option, runGodot } from './lib/common.mjs';

const suite = option('suite', 'res://tests');
const problems = [];
const started = Date.now();

const importRun = await runGodot(['--headless', '--path', GAME, '--import']);
if (importRun.code !== 0) problems.push(`import failed (exit ${importRun.code}${importRun.timedOut ? ', timeout' : ''})`);

rmSync(join(GAME, 'reports'), { recursive: true, force: true });
const [check, unit] = await Promise.all([
  runGodot(['--headless', '--path', GAME, '-s', 'res://tools/check_resources.gd']),
  runGodot(['--headless', '--path', GAME, '-s', 'res://addons/gdUnit4/bin/GdUnitCmdTool.gd',
    '--ignoreHeadlessMode', '-c', '-a', suite, '-rd', 'res://reports'], { timeoutMs: 300_000 }),
]);

const errorLines = (text) => text.split(/\r?\n/).filter((l) => /SCRIPT ERROR|Parse Error|^ERROR:|BROKEN res|FAILED|^\s+at: /.test(l)).slice(0, 40);

const checked = check.out.match(/CHECKED (\d+) BROKEN (\d+)/);
if (check.code !== 0 || !checked) problems.push(`resource check failed (exit ${check.code})`);

const summary = unit.out.match(/Overall Summary:\s*(\d+) test cases \| (\d+) errors \| (\d+) failures \| (\d+) flaky \| (\d+) skipped \| (\d+) orphans/);
if (!summary) problems.push(`tests did not finish (exit ${unit.code}${unit.timedOut ? ', timeout' : ''})`);
else {
  const [, total, errors, failures, flaky, skipped, orphans] = summary.map(Number);
  console.log(`tests: ${total}, errors: ${errors}, failures: ${failures}, flaky: ${flaky}, skipped: ${skipped}, orphans: ${orphans}`);
  if (total === 0) problems.push('no tests were found');
  if (errors || failures) problems.push(`${errors + failures} test(s) failed`);
  if (flaky) problems.push(`${flaky} flaky test(s)`);
  if (skipped) problems.push(`${skipped} skipped test(s)`);
  if (orphans) problems.push(`${orphans} orphan node(s): something is not freed`);
}
if (unit.code !== 0 && !problems.length) problems.push(`GdUnit4 exit ${unit.code}`);
if (checked) console.log(`resources: ${checked[1]} checked, ${checked[2]} broken`);

if (problems.length) {
  console.log([...errorLines(importRun.out), ...errorLines(check.out)].join('\n'));
  const at = unit.out.indexOf('Run Test Suite');
  console.log(unit.out.slice(at < 0 ? -4000 : at).split(/\r?\n/).filter((l) => l.trim() && !/PASSED|STARTED/.test(l)).slice(0, 120).join('\n'));
}
console.log(`time: ${((Date.now() - started) / 1000).toFixed(1)}s`);
if (existsSync(join(GAME, 'reports'))) console.log('report: game/reports/');
console.log(problems.length ? `RESULT: FAIL - ${problems.join('; ')}` : 'RESULT: PASS');
process.exit(problems.length ? 1 : 0);
