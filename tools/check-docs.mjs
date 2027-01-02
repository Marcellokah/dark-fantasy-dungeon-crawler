#!/usr/bin/env node
// node tools/check-docs.mjs [--base origin/main]   with --base it also checks what the PR must document
import { option, ROOT } from './lib/common.mjs';
import { localChanges } from './lib/diff.mjs';
import { docProblems, missingDocs } from './lib/docs.mjs';
import { missingNotes } from './lib/patch-notes.mjs';

const base = option('base');
const changes = base ? localChanges(base) : null;
const problems = [...docProblems(ROOT), ...(changes ? [...missingDocs(changes), ...missingNotes(changes)] : [])];
console.log(problems.length ? `RESULT: FAIL\n- ${problems.join('\n- ')}` : 'RESULT: PASS - docs are consistent');
process.exit(problems.length ? 1 : 0);
