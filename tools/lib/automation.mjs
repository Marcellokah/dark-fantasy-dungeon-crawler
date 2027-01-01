import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { ROOT } from './common.mjs';

export const CAUSES = ['logic', 'engine-api', 'spec-unclear', 'test-wrong', 'scene-setup', 'visual', 'performance', 'environment', 'docs', 'other'];
export const OPTIMIZE_EVERY = 10;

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
  return bad;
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
