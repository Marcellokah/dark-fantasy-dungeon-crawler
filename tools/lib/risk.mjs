// Pure checks on a PR. A file is { path, previous?, status, patch? }.
const TEST = /^game\/tests\/.+\.gd$|^tools\/tests\/.+\.test\.mjs$/;
const count = (lines, re) => lines.filter((l) => re.test(l)).length;

function changed(patch) {
  const lines = patch.split('\n');
  return {
    added: lines.filter((l) => l.startsWith('+') && !l.startsWith('+++')).map((l) => l.slice(1)),
    removed: lines.filter((l) => l.startsWith('-') && !l.startsWith('---')).map((l) => l.slice(1)),
  };
}

/** Ways in which a diff makes the existing tests weaker. */
export function weakenedTests(files) {
  const found = [];
  for (const f of files) {
    const wasTest = TEST.test(f.previous ?? f.path);
    if (!wasTest && !TEST.test(f.path)) continue;
    if (f.status === 'removed') { found.push(`${f.path}: test file deleted`); continue; }
    if (wasTest && !TEST.test(f.path)) { found.push(`${f.previous}: moved out of tests/`); continue; }
    const { added, removed } = changed(f.patch ?? '');
    const names = (ls) => ls.map((l) => l.match(/^\s*func\s+(test_\w+)|^test\((.+?), (?:async )?\(/)?.slice(1).find(Boolean)).filter(Boolean);
    const now = new Set(names(added));
    for (const n of names(removed)) if (!now.has(n)) found.push(`${f.path}: ${n} removed or renamed`);
    const assertion = /^\s*(await\s+)?assert_\w+\(|\bassert(\.\w+)?\(/;
    if (count(removed, assertion) > 0) found.push(`${f.path}: existing assertion changed or removed`);
    if (count(added, /do_skip|skip_reason|^\s*#\s*(func test_|assert_)|^test\.(skip|todo)\(|\bt\.(skip|todo)\(|^test\(.*\{\s*(skip|todo):|^\s*\/\/\s*(test\(|assert\b)/) > 0) found.push(`${f.path}: test skipped or commented out`);
  }
  return found;
}

/** Latest decisive review per person. The author and stale approvals do not count. */
export function isApproved(reviews, author, headSha) {
  const latest = new Map();
  for (const r of reviews) if (['APPROVED', 'CHANGES_REQUESTED', 'DISMISSED'].includes(r.state)) latest.set(r.user?.login, r);
  const decisive = [...latest.values()].filter((r) => r.user?.login && r.user.login !== author && r.user.type !== 'Bot');
  const trusted = (r) => ['OWNER', 'MEMBER', 'COLLABORATOR'].includes(r.author_association);
  return !decisive.some((r) => r.state === 'CHANGES_REQUESTED')
    && decisive.some((r) => r.state === 'APPROVED' && r.commit_id === headSha && trusted(r));
}
