#!/usr/bin/env node
// PreToolUse guard. Exit 2 blocks the call and shows the reason to Claude.
// It stops mistakes, not a determined attacker: the real gate is branch protection.
import { spawnSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

export function verdict({ tool_name: tool, tool_input: input = {} }, { branch, hasCommits }) {
  if (['Edit', 'Write', 'NotebookEdit'].includes(tool)) {
    const path = (input.file_path ?? input.notebook_path ?? '').replaceAll('\\', '/');
    if (/\/game\/addons\//.test(path)) return 'game/addons/ külső kód, ne módosítsd. Frissítés: docs/automation/third-party.md.';
    return null;
  }
  if (!['Bash', 'PowerShell'].includes(tool)) return null;
  // Quoted text (commit messages, issue bodies) is not a command.
  // Each line is its own command, unless it ends with a continuation mark.
  const cmd = (input.command ?? '').replace(/"[^"]*"|'[^']*'/g, '""').replace(/[\\`]\r?\n/g, ' ').replace(/\r?\n/g, ';');
  const has = (re) => re.test(cmd);
  if (has(/\bgh\s+pr\s+merge\b/)) return 'Közvetlen merge tilos. Használd: node tools/automerge.mjs <PR>.';
  if (has(/\bgh\s+pr\s+review\b.*(--approve|\s-a\b)/)) return 'PR-t csak ember hagyhat jóvá.';
  const raw = input.command ?? '';
  if (has(/\bgh\s+api\b/) && /\bevent\W{1,10}APPROVE\b/.test(raw)) return 'PR-t csak ember hagyhat jóvá.';
  if ((has(/\bgh\b[^|;&]*--remove-label\b/) && /--remove-label[\s=]+("[^"]*|'[^']*|[^\s"']*)needs-human/.test(raw)) || (has(/\bgh\s+api\b/) && /needs-human/.test(raw) && /\bDELETE\b/.test(raw))) return 'A needs-human címkét csak ember veheti le.';
  if (has(/\bgit\b[^|;&]*\s(--no-verify)\b/)) return 'A hookok kihagyása (--no-verify) tilos.';
  if (has(/\bgit\b[^|;&]*\bpush\b[^|;&]*(\s--force(?!-with-lease)|\s-f\b|\s\+\S)/)) return 'Force push tilos.';
  if (has(/\bgit\b[^|;&]*\bpush\b[^|;&]*(\s|:)(main|master)\b/)) return 'Közvetlen push a main ágra tilos, nyiss PR-t.';
  const onMain = ['main', 'master'].includes(branch) && hasCommits;
  const switches = has(/\bgit\b[^|;&]*\b(switch|checkout)\b/);
  // Pushing another branch by name is fine from main; a bare push or HEAD is not.
  const pushesOther = /\bgit\s+push\s+(-\S+\s+)*[^\s|;&-][^\s|;&]*\s+(?!HEAD\b)[^\s|;&-]/;
  const pushesMain = has(/\bgit\b[^|;&]*\bpush\b/) && !has(pushesOther);
  if (onMain && !switches && (pushesMain || has(/\bgit\b[^|;&]*\bcommit\b/))) return 'A main ágon vagy. Előbb: git switch -c feat/<issue>-<nev>.';
  return null;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const event = JSON.parse(readFileSync(0, 'utf8'));
  const run = (args) => spawnSync('git', args, { cwd: event.cwd, encoding: 'utf8' });
  const reason = verdict(event, {
    branch: run(['branch', '--show-current']).stdout?.trim(),
    hasCommits: run(['rev-parse', '--verify', '-q', 'HEAD']).status === 0,
  });
  if (reason) { console.error(reason); process.exit(2); }
}
