#!/usr/bin/env node
// Numbers behind /optimize. --all also includes logs that were already analysed.
import { automationStats, trialBreakSummary } from './lib/automation.mjs';
import { flag } from './lib/common.mjs';

const { logs, fresh } = automationStats();
const set = flag('all') ? logs : fresh;
console.log(`logs: ${logs.length}, not analysed yet: ${fresh.length}, shown: ${set.length}`);
if (!set.length) process.exit(0);
console.log(`average fix rounds: ${(set.reduce((a, l) => a + l.fix_rounds, 0) / set.length).toFixed(2)}, stuck: ${set.filter((l) => l.result === 'stuck').length}`);
console.log(trialBreakSummary(set));
const causes = new Map();
for (const l of set) for (const f of l.failures) causes.set(f.cause, [...(causes.get(f.cause) ?? []), `${l.file}: ${f.what}`]);
for (const [cause, where] of [...causes].sort((a, b) => b[1].length - a[1].length)) console.log(`\n${cause} (${where.length})\n- ${where.join('\n- ')}`);
for (const key of ['ci_only_failures', 'slow_steps', 'repeated_manual_steps', 'human_corrections', 'rules_broken']) {
  const items = set.flatMap((l) => l[key].map((x) => `${l.file}: ${typeof x === 'string' ? x : JSON.stringify(x)}`));
  if (items.length) console.log(`\n${key} (${items.length})\n- ${items.join('\n- ')}`);
}
const used = new Map();
for (const l of set) for (const s of l.skills_used) used.set(s, (used.get(s) ?? 0) + 1);
console.log(`\nskills used: ${[...used].map(([k, v]) => `${k} x${v}`).join(', ') || 'none'}`);
console.log(`files: ${set.map((l) => l.file).join(', ')}`);
