// Pure part of tools/defer.mjs: which bugs go to which issue, and what is still missing there.

export const markerOf = (issue) => `<!-- deferred from #${issue} -->`;

/** Target issue -> lines to write there. */
export function deferredByIssue(log) {
  const out = new Map();
  for (const f of log.failures ?? []) {
    if (f.deferred_to === undefined) continue;
    // One line for one bug, so a repeated run can recognise it.
    const line = `- [ ] ${f.what.replace(/\s+/g, ' ').trim()} (${f.cause})`;
    out.set(f.deferred_to, [...new Set([...(out.get(f.deferred_to) ?? []), line])]);
  }
  return out;
}

/** The comment to post, or null when every line is already there. Ticked boxes count as there. */
export function deferComment(issue, lines, comments) {
  const there = new Set(comments.filter((c) => c.includes(markerOf(issue))).flatMap((c) => c.split(/\r?\n/)).map((l) => l.trim().replace(/^- \[[xX]\]/, '- [ ]')));
  const fresh = lines.filter((l) => !there.has(l));
  return fresh.length ? `${markerOf(issue)}\nA #${issue} átnézésén talált, erre a feladatra hagyott hibák:\n${fresh.join('\n')}\n` : null;
}

/** Writes the deferred bugs of the logs to their issues. Every target is checked before the first comment. */
export function deferAll(logs, { issue, comment }) {
  const jobs = logs.flatMap((log) => [...deferredByIssue(log)].map(([to, lines]) => ({ from: log.issue, to, lines })));
  const problems = [];
  for (const job of jobs) {
    const target = issue(job.to);
    if (!target) problems.push(`#${job.to} is not an issue (deferred from #${job.from})`);
    else if (target.state !== 'OPEN') problems.push(`#${job.to} is closed (deferred from #${job.from})`);
    else job.body = deferComment(job.from, job.lines, target.comments);
  }
  if (problems.length) return { problems, posted: [] };
  const todo = jobs.filter((job) => job.body);
  for (const job of todo) comment(job.to, job.body);
  return { problems, posted: todo.map((job) => job.to) };
}
