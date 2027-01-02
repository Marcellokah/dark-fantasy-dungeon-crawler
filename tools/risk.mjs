#!/usr/bin/env node
// node tools/risk.mjs --tests-only --base <commit>    did anyone weaken a test since <commit>?
import { option } from './lib/common.mjs';
import { localChanges } from './lib/diff.mjs';
import { weakenedTests } from './lib/risk.mjs';

const weak = weakenedTests(localChanges(option('base', 'origin/main')));
console.log(weak.length ? `RESULT: FAIL - tests were weakened\n${weak.join('\n')}` : 'RESULT: PASS - no test was weakened');
process.exit(weak.length ? 1 : 0);
