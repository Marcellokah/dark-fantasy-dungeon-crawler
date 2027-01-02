#!/usr/bin/env node
// node tools/defer.mjs <log.json...>
// Writes the bugs marked "deferred_to": <issue> as a comment on that issue. Safe to run again.
// tools/automerge.mjs does this by itself for the new and changed logs of the PR.
import { readFileSync } from 'node:fs';
import { validateLog } from './lib/automation.mjs';
import { deferAll } from './lib/defer.mjs';
import { issueAccess } from './lib/gh.mjs';

const stop = (text, code) => { console.log(`RESULT: ${text}`); process.exit(code); };
const files = process.argv.slice(2);
if (!files.length) stop('usage: node tools/defer.mjs <docs/automation/log/….json>', 2);
const logs = files.map((file) => {
  try {
    const log = JSON.parse(readFileSync(file, 'utf8'));
    const bad = validateLog(log);
    if (bad.length) throw new Error(bad.join('; '));
    return log;
  } catch (e) { return stop(`FAIL - ${file}: ${e.message}`, 2); }
});
const { problems, posted } = deferAll(logs, issueAccess);
if (problems.length) stop(`FAIL - ${problems.join('; ')}`, 1);
stop(`PASS - ${posted.length ? `written to ${posted.map((n) => `#${n}`).join(', ')}` : 'nothing new to write'}`, 0);
