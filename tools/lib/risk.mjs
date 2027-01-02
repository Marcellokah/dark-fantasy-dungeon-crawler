// Pure decision logic. A file is { path, previous?, status, patch? }.
// Auto-merge is an allowlist: anything unknown needs a human.
const LOW = [
  /^game\/src\/.+\.gd(\.uid)?$/,
  /^game\/tests\/.+\.gd(\.uid)?$/,
  /^docs\/devlog\/.+\.md$/,
  /^docs\/automation\/log\/.+\.json$/,
];
const REASONS = [
  [/^(\.claude|\.github|tools)\/|^CLAUDE\.md$|^game\/tools\//, 'automation'],
  [/^docs\/story\//, 'story'],
  [/^docs\/specs\//, 'spec'],
  [/^game\/addons\//, 'third-party code'],
  [/^game\/.+\.(tscn|scn)$/, 'scene'],
  [/^game\/.+\.(tres|res)$/, 'game data or balance'],
  [/^game\/(assets\/|.+\.(gdshader|png|jpg|glb|gltf|blend|ogg|wav|mp3|exr|hdr)$)/, 'visuals or audio'],
];
const MAX_LINES = 400;
const TEST = /^game\/tests\/.+\.gd$/;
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
    const names = (ls) => ls.map((l) => l.match(/^\s*func\s+(test_\w+)/)?.[1]).filter(Boolean);
    const now = new Set(names(added));
    for (const n of names(removed)) if (!now.has(n)) found.push(`${f.path}: ${n} removed or renamed`);
    const assertion = /^\s*(await\s+)?assert_\w+\(/;
    if (count(removed, assertion) > 0) found.push(`${f.path}: existing assertion changed or removed`);
    if (count(added, /do_skip|skip_reason|^\s*#\s*(func test_|assert_)/) > 0) found.push(`${f.path}: test skipped or commented out`);
  }
  return found;
}

export function classify(files, labels = []) {
  const reasons = new Set();
  let lines = 0;
  if (!files.length) reasons.add('empty change');
  if (labels.includes('needs-human')) reasons.add('needs-human label');
  for (const f of files) {
    for (const path of [f.path, f.previous].filter(Boolean)) {
      if (LOW.some((re) => re.test(path))) continue;
      reasons.add(`${REASONS.find(([re]) => re.test(path))?.[1] ?? 'other'}: ${path}`);
    }
    if (!/\.gd$/.test(f.path)) continue;
    if (f.patch === undefined && f.status !== 'renamed') { reasons.add(`diff not available: ${f.path}`); continue; }
    const { added, removed } = changed(f.patch ?? '');
    lines += added.length + removed.length;
    if (/^game\/src\//.test(f.path)) {
      if (f.status === 'removed') reasons.add(`code deleted: ${f.path}`);
      // A changed tunable is a balance decision, a new one is described in the spec.
      if (count(removed, /^\s*(@export.*|const\s+\w+.*|var\s+\w+.*)=\s*-?[\d.]+/)) reasons.add(`tuning value changed: ${f.path}`);
    }
  }
  if (lines > MAX_LINES) reasons.add(`large change: ${lines} lines (limit ${MAX_LINES})`);
  for (const w of weakenedTests(files)) reasons.add(`weaker test - ${w}`);
  return { level: reasons.size ? 'human' : 'auto', reasons: [...reasons] };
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

/** The human-gate status. A missing issue wins over low risk and over an approval. */
export function gateDecision({ risk, approved, noIssue }) {
  if (noIssue) return { state: 'failure', description: noIssue };
  if (risk.level === 'auto') return { state: 'success', description: 'Low risk: no human review needed' };
  if (approved) return { state: 'success', description: 'Approved by the other developer' };
  return { state: 'pending', description: `Needs the other developer: ${risk.reasons[0]}` };
}
