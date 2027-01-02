#!/usr/bin/env node
// Breaks the game on purpose in temporary copies, several at once, and shows which breaks the tests catch.
// node tools/mutate.mjs <list.json>      The working folder is never changed.
// [{ "name": "roll is free", "suite": "res://tests/combat",
//    "edits": [{ "file": "game/src/combat/stamina.gd", "find": "exact text, once in the file", "replace": "broken text" }] }]
// suite is optional (default: every test). Exit 0 only when every break was CAUGHT.
import { spawn } from 'node:child_process';
import { cpSync, mkdtempSync, readFileSync, realpathSync, rmSync, writeFileSync } from 'node:fs';
import { availableParallelism, tmpdir } from 'node:os';
import { join } from 'node:path';
import { GAME, ROOT } from './lib/common.mjs';
import { breakText, judge, listProblems } from './lib/mutate.mjs';

const stop = (text, code) => { console.log(`RESULT: FAIL - ${text}`); process.exit(code); };
let list;
try { list = JSON.parse(readFileSync(process.argv[2] ?? '', 'utf8')); } catch (e) { stop(`cannot read the list: ${e.message}`, 2); }
const problems = listProblems(list);
if (problems.length) stop(`the list is wrong:\n${problems.join('\n')}`, 2);

const started = Date.now();
const COPIES = Math.min(list.length, Math.max(1, Math.min(4, Math.floor(availableParallelism() / 4))));
const base = mkdtempSync(join(tmpdir(), 'game-broken-'));
const cleanUp = () => rmSync(base, { recursive: true, force: true, maxRetries: 5 });
for (const signal of ['SIGINT', 'SIGTERM']) process.on(signal, () => { cleanUp(); process.exit(130); });

const runTests = (copy, suite, extra = []) => new Promise((resolve) => {
  const p = spawn(process.execPath, [join(copy, 'tools', 'test.mjs'), '--suite', suite, ...extra], { cwd: copy });
  let out = '';
  p.stdout.on('data', (d) => { out += d; });
  p.stderr.on('data', (d) => { out += d; });
  p.on('close', (code) => resolve({ code, out }));
});

try {
  const first = join(base, '0');
  cpSync(GAME, join(first, 'game'), { recursive: true, filter: (p) => p !== join(GAME, 'reports') });
  cpSync(join(ROOT, 'tools'), join(first, 'tools'), { recursive: true });
  // Unbroken first: with a red test every break would look caught. This run also imports, the rest need not.
  const suites = [...new Set(list.map((m) => m.suite ?? 'res://tests'))];
  for (const [i, suite] of suites.entries()) {
    const clean = await runTests(first, suite, i ? ['--no-import'] : []);
    if (clean.code !== 0) { cleanUp(); stop(`${suite} fails without any break:\n${clean.out.trim()}`, 2); }
  }
  for (let i = 1; i < COPIES; i++) cpSync(first, join(base, String(i)), { recursive: true });

  const results = [];
  const queue = [...list.entries()];
  await Promise.all(Array.from({ length: COPIES }, async (_, c) => {
    const copy = join(base, String(c));
    for (let job = queue.shift(); job; job = queue.shift()) {
      const [i, { name, suite = 'res://tests', edits }] = job;
      const originals = new Map();
      let result;
      try {
        for (const e of edits) {
          // One key for one file, also when Windows lets the same file be written in two ways.
          const path = realpathSync.native(join(copy, e.file));
          const text = readFileSync(path, 'utf8');
          if (!originals.has(path)) originals.set(path, text);
          writeFileSync(path, breakText(text, e));
        }
        result = judge(await runTests(copy, suite, ['--no-import', '--jobs', '2']));
      } catch (e) {
        result = { verdict: 'INVALID', detail: e.message };
      }
      for (const [path, text] of originals) writeFileSync(path, text);
      results[i] = { name, ...result };
    }
  }));
  for (const r of results) console.log(`${r.verdict.padEnd(8)} ${r.name}: ${r.detail}`);
  const count = (v) => results.filter((r) => r.verdict === v).length;
  const bad = results.length - count('CAUGHT');
  console.log(`breaks: ${results.length}, caught: ${count('CAUGHT')}, survived: ${count('SURVIVED')}, invalid: ${count('INVALID')}`);
  console.log(`time: ${((Date.now() - started) / 1000).toFixed(1)}s`);
  console.log(bad ? 'RESULT: FAIL - not every break was caught' : 'RESULT: PASS');
  process.exitCode = bad ? 1 : 0;
} finally {
  cleanUp();
}
