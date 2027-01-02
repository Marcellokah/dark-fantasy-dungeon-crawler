#!/usr/bin/env node
// node tools/check-docs.mjs [--base origin/main]   with --base it also checks what the PR must document
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { option, ROOT } from './lib/common.mjs';
import { localChanges } from './lib/diff.mjs';
import { docProblems, missingDocs, missingTrialBreaks } from './lib/docs.mjs';
import { missingNotes } from './lib/patch-notes.mjs';

const base = option('base');
const changes = base ? localChanges(base) : null;
// An unreadable log is already reported by docProblems.
const readLog = (path) => { try { return Object(JSON.parse(readFileSync(join(ROOT, path), 'utf8'))); } catch { return { trial_breaks: '' }; } };
const problems = [...docProblems(ROOT), ...(changes ? [...missingDocs(changes), ...missingTrialBreaks(changes, readLog), ...missingNotes(changes)] : [])];
console.log(problems.length ? `RESULT: FAIL\n- ${problems.join('\n- ')}` : 'RESULT: PASS - docs are consistent');
process.exit(problems.length ? 1 : 0);
