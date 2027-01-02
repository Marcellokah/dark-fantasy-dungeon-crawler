/**
 * Why a PR may not go in without an issue, or null when its title ends with a real one.
 * find(number) returns the issue, or null when it does not exist.
 */
export async function issueProblem(title, find) {
  const number = /\(#([1-9]\d*)\)\s*$/.exec(title ?? '')?.[1];
  if (!number) return 'The PR title needs an issue at the end, like "feat: main menu (#12)"';
  const issue = await find(number);
  // GitHub answers for pull requests on the issues address too.
  return issue && !issue.pull_request ? null : `#${number} is not an issue in this repository`;
}
