#!/usr/bin/env node
// node tools/review.mjs <PR> --qa PASS --reviewer PASS --rounds 0 --report <file> --reviewed <commit>
// Records the verdict of the qa and reviewer agents on the PR. GitHub ties it to the commit.
// Merging main in afterwards needs no new review while the PR's own files stay the same: CI tests the mix.
// --tests-reason "...": why existing tests changed.
import { existsSync, readFileSync } from 'node:fs';
import { git, option } from './lib/common.mjs';
import { localChanges } from './lib/diff.mjs';
import { gh } from './lib/gh.mjs';
import { nextStep, reviewBody, unreviewed } from './lib/review.mjs';
import { weakenedTests } from './lib/risk.mjs';

const stop = (text, code = 1) => { console.log(`RESULT: ${text}`); process.exit(code); };
const pr = process.argv[2];
const [report, reviewed] = [option('report'), option('reviewed')];
if (!/^\d+$/.test(pr ?? '') || !report || !reviewed) stop('usage: node tools/review.mjs <PR> --qa PASS|FAIL --reviewer PASS|FAIL --rounds <n> --report <file> --reviewed <commit>', 2);

if (!existsSync(report)) stop(`NOT RECORDED - report not found: ${report}`, 2);
if (!git(['rev-parse', '--verify', '-q', `${reviewed}^{commit}`], { allowFail: true })) stop(`NOT RECORDED - reviewed commit not found: ${reviewed}`, 2);

const testsReason = option('tests-reason');
const { step, reason } = nextStep({
  qa: option('qa'), reviewer: option('reviewer'), rounds: Number(option('rounds')?.trim() || NaN),
  weakened: weakenedTests(localChanges('origin/main')), testsReason,
});
if (step === 'error') stop(`NOT RECORDED - ${reason}`, 2);
if (step === 'fix') stop(`NOT RECORDED - fix the findings and review again (${reason})`);

if (git(['status', '--porcelain']).trim()) stop('NOT RECORDED - commit or remove the local changes first');
const head = git(['rev-parse', 'HEAD']).trim();
const { headRefOid, state } = JSON.parse(gh(['pr', 'view', pr, '--json', 'headRefOid,state']).out);
if (state !== 'OPEN') stop(`NOT RECORDED - PR ${pr} is ${state}`);
if (headRefOid !== head) stop(`NOT RECORDED - the PR is at ${headRefOid.slice(0, 7)}, this folder at ${head.slice(0, 7)}`);
const late = unreviewed(git, { reviewed, head, main: 'origin/main' });
if (late.length) stop(`NOT RECORDED - changed after the review, review again:\n${late.join('\n')}`);

const text = readFileSync(report, 'utf8').trim();
if (!text) stop('NOT RECORDED - the report is empty', 2);
const body = reviewBody(step === 'pass' ? 'pass' : 'fail', `${text}${testsReason ? `\n\n**Módosított meglévő tesztek oka:** ${testsReason}` : ''}`);
// The label goes first: the gate runs when the review arrives.
if (step === 'human') gh(['pr', 'edit', pr, '--add-label', 'needs-human']);
gh(['api', '-X', 'POST', `repos/{owner}/{repo}/pulls/${pr}/reviews`, '--input', '-'], { input: JSON.stringify({ commit_id: head, event: 'COMMENT', body }) });
console.log(step === 'pass' ? 'RESULT: PASS recorded' : 'RESULT: FAIL recorded - a developer must decide');
