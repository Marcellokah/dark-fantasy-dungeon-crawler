// Pure decision logic of the merge gate: an automatic review of the latest commit,
// and a human only when the fix rounds ran out.
import { isApproved } from './risk.mjs';

export const MAX_ROUNDS = 3;
const MARK = /^<!-- auto-review: (pass|fail) -->/;
const trusted = (r) => ['OWNER', 'MEMBER', 'COLLABORATOR'].includes(r.author_association);

export const reviewBody = (result, report) => `<!-- auto-review: ${result} -->\n${report}`;

/** What follows from the two verdicts. rounds: fix rounds already done. */
export function nextStep({ qa, reviewer, rounds, weakened = [], testsReason }) {
  const error = (reason) => ({ step: 'error', reason });
  if (![qa, reviewer].every((v) => ['PASS', 'FAIL'].includes(v))) return error('--qa and --reviewer must be PASS or FAIL');
  if (!Number.isInteger(rounds) || rounds < 0) return error('--rounds must be the number of finished fix rounds');
  if (qa === 'FAIL' || reviewer === 'FAIL') {
    return rounds >= MAX_ROUNDS ? { step: 'human' } : { step: 'fix', reason: `${rounds} of ${MAX_ROUNDS} fix rounds used` };
  }
  // A forgotten value would take the next option as the reason.
  if (weakened.length && (!testsReason?.trim() || testsReason.startsWith('--'))) return error(`existing tests changed, explain it with --tests-reason:\n${weakened.join('\n')}`);
  return { step: 'pass' };
}

/** Files changed after the reviewed commit that the review should have seen. */
export const lateChanges = (paths) => paths.filter((p) => !/^docs\/(devlog\/.+\.md|automation\/log\/.+\.json)$/.test(p));

const names = (text) => text.split('\0').map((l) => l.trim()).filter(Boolean);

/**
 * Files that need a new review at head. A file that only came in from main does not:
 * it is exactly main's version, and the PR had not touched it before the review.
 * A file that main changed and the PR still holds differently always does, even when it looks
 * the same as at the review: the merge may have thrown away what main fixed. Unless main's version
 * was once the PR's own, as with a PR built on another one: the PR moved on from it knowingly.
 * git(args) returns the output of a git command.
 */
export function unreviewed(git, { reviewed, head, main }) {
  const before = git(['merge-base', main, reviewed]).trim();
  const now = git(['merge-base', main, head]).trim();
  const diff = (from, to) => names(git(['diff', '--name-only', '--no-renames', '-z', from, to]));
  // The log also knows files the PR added and removed again: a merge can bring those back.
  const own = new Set([
    ...diff(before, reviewed),
    ...names(git(['log', '--format=', '--name-only', '--no-renames', '-z', `${before}..${reviewed}`])),
  ]);
  const notMain = new Set(diff(now, head));
  const late = diff(reviewed, head).filter((p) => own.has(p) || notMain.has(p));
  // Mode and content of a file, as in "100644 <blob>".
  const inMain = (p) => git(['ls-tree', now, '--', `:(literal)${p}`]).replace(/^(\d+) \w+ (\w+)\t[^]*$/, '$1 $2');
  const hadBefore = (p) => [...git(['log', '-m', '--format=', '--raw', '--no-abbrev', '--no-renames', `${before}..${reviewed}`, '--', `:(literal)${p}`])
    .matchAll(/^:\d+ (\d+) \w+ (\w+) /gm)].map((m) => `${m[1]} ${m[2]}`);
  const overruled = diff(before, now).filter((p) => notMain.has(p) && !hadBefore(p).includes(inMain(p)));
  return lateChanges([...new Set([...late, ...overruled])]);
}

/** The human-gate status. reviews are in the order GitHub lists them, oldest first. */
export function gateDecision({ reviews, labels, noIssue, author, headSha }) {
  if (noIssue) return { state: 'failure', description: noIssue };
  const latest = new Map();
  for (const r of reviews) if (trusted(r) && ['APPROVED', 'CHANGES_REQUESTED', 'DISMISSED'].includes(r.state)) latest.set(r.user?.login, r.state);
  for (const [login, state] of latest) if (state === 'CHANGES_REQUESTED') return { state: 'failure', description: `${login} asked for changes` };
  if (labels.includes('needs-human')) {
    if (isApproved(reviews.filter(trusted), author, headSha)) return { state: 'success', description: 'Approved by the other developer' };
    return { state: 'pending', description: 'Automatic fixing got stuck: a developer must approve, or remove the needs-human label' };
  }
  const verdicts = reviews.filter((r) => trusted(r) && r.commit_id === headSha).map((r) => MARK.exec(r.body ?? '')?.[1]).filter(Boolean);
  if (verdicts.at(-1) === 'pass') return { state: 'success', description: 'Automatic review passed' };
  return { state: 'pending', description: 'Waiting for a passed automatic review of the latest commit' };
}
