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
