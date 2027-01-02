// Patch notes live in the devlog entries, one file per PR, so parallel PRs never conflict.
import { existsSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { git } from './common.mjs';

const TYPES = ['New', 'Changed', 'Fixed', 'Internal'];
const TAGS = ['story', 'visual', 'balance'];
const NAME = /^(\d{4}-\d{2}-\d{2})-(\d+)-.+\.md$/;
const DEVLOG = 'docs/devlog';
/** True when some "old → new" pair has numbers on both sides and they differ. */
function showsChange(text) {
  const numbers = (part) => [...part.matchAll(/[−-]?\d+(?:[.,]\d+)?/g)].map(([n]) => Number(n.replace('−', '-').replace(',', '.')));
  return text.split(/[,;]\s/).some((pair) => {
    const [left, right = ''] = pair.split('→');
    const [before, after] = [left.slice(left.lastIndexOf(': ') + 1), right].map(numbers);
    return before.length > 0 && after.length > 0 && before.join() !== after.join();
  });
}

/** The notes of a devlog. notes is null when it has no "## Patch notes" section. */
export function parseNotes(text) {
  const sections = [...text.replace(/\r\n/g, '\n').replace(/<!--[\s\S]*?-->/g, '').matchAll(/^## Patch notes[ \t]*$([\s\S]*?)(?=^## |$(?![\s\S]))/gm)];
  if (!sections.length) return { notes: null, problems: [] };
  if (sections.length > 1) return { notes: [], problems: ['only one Patch notes section is allowed'] };
  const section = sections[0][1];
  const notes = [];
  const problems = [];
  for (const line of section.split('\n').map((l) => l.trim()).filter(Boolean)) {
    const [, type, tagText = '', body] = /^- (\w+)((?: \[\w+\])*):\s+(\S.*)$/.exec(line) ?? [];
    const tags = [...tagText.matchAll(/\w+/g)].map(([t]) => t);
    if (!TYPES.includes(type) || !tags.every((t) => TAGS.includes(t))) {
      problems.push(`patch note must look like "- ${TYPES.join('|')} [${TAGS.join('|')}]: text", got "${line}"`);
    } else if (type !== 'New' && tags.includes('balance') && !showsChange(body)) {
      problems.push(`balance note needs the old and new value, like "40 → 46": "${line}"`);
    } else notes.push({ type, tags, text: body });
  }
  if (!notes.length && !problems.length) problems.push('the Patch notes section is empty');
  return { notes, problems };
}

/** New devlogs without patch notes. Wrong notes are found by docProblems. */
export function missingNotes(files) {
  return files
    .filter((f) => f.status === 'added' && f.path.startsWith(`${DEVLOG}/`) && !/\/_/.test(f.path))
    .filter((f) => !parseNotes((f.patch ?? '').split('\n').filter((l) => l.startsWith('+')).map((l) => l.slice(1)).join('\n')).notes)
    .map((f) => `${f.path}: the "## Patch notes" section is missing`);
}

const line = ({ tags, text, issue }) => `${tags.map((t) => `[${t}] `).join('')}${text}${issue ? ` (#${issue})` : ''}`;

/** entries: { date, issue, notes } */
export function render(entries) {
  const out = ['# Patch notes'];
  const dates = [...new Set(entries.map((e) => e.date))].sort().reverse();
  for (const date of dates) {
    const notes = entries.filter((e) => e.date === date).sort((a, b) => b.issue - a.issue).flatMap((e) => e.notes.map((n) => ({ ...n, issue: e.issue })));
    out.push(`## ${date}`);
    for (const type of TYPES) {
      const own = notes.filter((n) => n.type === type);
      if (own.length) out.push(`### ${type}`, own.map((n) => `- ${line(n)}`).join('\n'));
    }
  }
  return `${out.join('\n\n')}\n`;
}

/** Every devlog entry with patch notes. Throws when one is wrong. */
export function readEntries(root) {
  const dir = join(root, DEVLOG);
  const entries = [];
  for (const name of existsSync(dir) ? readdirSync(dir) : []) {
    const [, date, issue] = NAME.exec(name) ?? [];
    if (!date) continue;
    const { notes, problems } = parseNotes(readFileSync(join(dir, name), 'utf8'));
    if (problems.length) throw new Error(`${name}: ${problems[0]}`);
    if (notes) entries.push({ date, issue: Number(issue), notes });
  }
  return entries;
}

/** Notes merged to origin/main since the last save(), marked ones first. The position is kept in .git, per clone. */
export function newNotes(root) {
  const run = (...args) => git(args, { cwd: root, allowFail: true });
  const head = run('rev-parse', '--verify', '-q', 'origin/main').trim();
  if (!head) return { lines: [], save: () => {} };
  const file = join(resolve(root, run('rev-parse', '--git-common-dir').trim()), 'patch-notes-seen');
  const seen = existsSync(file) ? readFileSync(file, 'utf8').trim() : '';
  const save = () => writeFileSync(file, head);
  if (!/^[0-9a-f]{40}$/.test(seen) || seen === head) return { lines: [], save };
  const notes = run('diff', '--name-only', '--no-renames', '--diff-filter=A', '-z', seen, head, '--', DEVLOG).split('\0').filter(Boolean).flatMap((path) => {
    const issue = NAME.exec(path.slice(DEVLOG.length + 1))?.[2];
    return (parseNotes(run('show', `${head}:${path}`)).notes ?? []).map((n) => ({ ...n, issue }));
  });
  const marked = (n) => Number(n.tags.length > 0);
  return { lines: notes.sort((a, b) => marked(b) - marked(a)).map((n) => `${n.type}: ${line(n)}`), save };
}
