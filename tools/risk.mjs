#!/usr/bin/env node
// node tools/risk.mjs [--base origin/main]            who may merge this branch?
// node tools/risk.mjs --tests-only --base <commit>    did anyone weaken a test since <commit>?
import { flag, git, option } from './lib/common.mjs';
import { localChanges } from './lib/diff.mjs';
import { classify, weakenedTests } from './lib/risk.mjs';

const fallback = git(['rev-parse', '--verify', '-q', 'origin/main'], { allowFail: true }) ? 'origin/main' : 'main';
const files = localChanges(option('base', fallback));
if (flag('tests-only')) {
  const weak = weakenedTests(files);
  console.log(weak.length ? `RESULT: FAIL - tests were weakened\n${weak.join('\n')}` : 'RESULT: PASS - no test was weakened');
  process.exit(weak.length ? 1 : 0);
}
const { level, reasons } = classify(files);
console.log(`RISK: ${level}`);
for (const r of reasons) console.log(`- ${r}`);
