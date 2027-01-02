import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { ROOT } from './common.mjs';

export const CAUSES = ['logic', 'engine-api', 'spec-unclear', 'test-wrong', 'scene-setup', 'visual', 'performance', 'environment', 'docs', 'other'];
export const OPTIMIZE_EVERY = 10;
export const TRIAL_BREAKS = 'trial_breaks: { "total": 12, "missed": 3 } (missed: not caught at first), or a reason of at least 15 characters why there were none';

const isReason = (v) => typeof v === 'string' && v.trim().length >= 15;
const isCount = (v) => Number.isInteger(v?.total) && Number.isInteger(v?.missed) && v.total >= 1 && v.missed >= 0 && v.missed <= v.total;

/** Problems in one task log. Empty means valid. */
export function validateLog(log) {
  const bad = [];
  const need = (ok, msg) => { if (!ok) bad.push(msg); };
  need(Number.isInteger(log.issue) && log.issue >= 0, 'issue: whole number (0 = trial)');
  need(/^\d{4}-\d{2}-\d{2}$/.test(log.date ?? ''), 'date: YYYY-MM-DD');
  need(['done', 'stuck'].includes(log.result), 'result: done | stuck');
  need(Number.isInteger(log.fix_rounds) && log.fix_rounds >= 0 && log.fix_rounds <= 3, 'fix_rounds: 0-3');
  for (const key of ['failures', 'ci_only_failures', 'slow_steps', 'repeated_manual_steps', 'human_corrections', 'rules_broken', 'skills_used']) {
    need(Array.isArray(log[key]), `${key}: array`);
  }
  for (const f of Array.isArray(log.failures) ? log.failures : []) need(CAUSES.includes(f.cause) && f.what, `failures: cause (${CAUSES.join(', ')}) and what`);
  for (const f of Array.isArray(log.failures) ? log.failures : []) {
    if (f.deferred_to !== undefined) need(Number.isInteger(f.deferred_to) && f.deferred_to > 0 && f.deferred_to !== log.issue, 'failures: deferred_to is the number of another issue');
  }
  // Logs from before this field stay valid; check-docs asks for it in new ones.
  if ('trial_breaks' in log) need(isReason(log.trial_breaks) || isCount(log.trial_breaks), TRIAL_BREAKS);
  return bad;
}

/** What the developers' own trial breaks showed, for /optimize. */
export function trialBreakSummary(logs) {
  const counted = logs.filter((l) => isCount(l.trial_breaks));
  const sum = (key) => counted.reduce((a, l) => a + l.trial_breaks[key], 0);
  const lines = [`trial breaks: ${sum('total')} in ${counted.length} logs, ${sum('missed')} missed at first`];
  for (const l of logs) if (isReason(l.trial_breaks)) lines.push(`- ${l.file}: ${l.trial_breaks}`);
  const none = logs.filter((l) => !('trial_breaks' in l)).map((l) => l.file);
  if (none.length) lines.push(`not recorded: ${none.join(', ')}`);
  return lines.join('\n');
}

export function readLogs(root = ROOT) {
  const dir = join(root, 'docs/automation/log');
  if (!existsSync(dir)) return [];
  return readdirSync(dir).filter((f) => f.endsWith('.json')).sort().map((file) => ({ file, ...JSON.parse(readFileSync(join(dir, file), 'utf8')) }));
}

/** Each optimize report lists the logs it has already seen in a "Naplók:" line. */
export function automationStats(root = ROOT) {
  const logs = readLogs(root);
  const dir = join(root, 'docs/automation/optimize');
  const seen = new Set((existsSync(dir) ? readdirSync(dir) : []).filter((f) => f.endsWith('.md'))
    .flatMap((f) => readFileSync(join(dir, f), 'utf8').match(/[\w-]+\.json/g) ?? []));
  const fresh = logs.filter((l) => !seen.has(l.file));
  return { logs, fresh, sinceLast: fresh.length, due: fresh.length >= OPTIMIZE_EVERY };
}
