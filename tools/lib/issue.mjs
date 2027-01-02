/**
 * Why a PR may not go in without an issue, or null when it names a real one.
 * find(number) returns the issue, or null when it does not exist.
 */
export async function issueProblem(title, find) {
  const numbers = [...(title ?? '').matchAll(/\(#([1-9]\d*)\)/g)].map(([, number]) => number);
  if (!numbers.length) return 'The PR title needs an issue, like "feat: main menu (#12)"';
  for (const number of numbers) {
    const issue = await find(number);
    // GitHub answers for pull requests on the issues address too.
    if (issue && !issue.pull_request) return null;
  }
  return `#${numbers.join(', #')} is not an issue in this repository`;
}
