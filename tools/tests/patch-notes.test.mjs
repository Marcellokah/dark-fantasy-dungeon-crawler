import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { cpSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { ROOT } from '../lib/common.mjs';
import { docProblems } from '../lib/docs.mjs';
import { missingNotes, newNotes, parseNotes, render } from '../lib/patch-notes.mjs';

const log = (...lines) => `# A (#1)\n\n**Mi készült el:** x\n\n## Patch notes\n${lines.join('\n')}\n`;
const problems = (...lines) => parseNotes(log(...lines)).problems;
const repo = () => {
  const root = mkdtempSync(join(tmpdir(), 'notes-'));
  const git = (...args) => {
    const r = spawnSync('git', ['-c', 'user.name=t', '-c', 'user.email=t@example.test', ...args], { cwd: root, encoding: 'utf8' });
    assert.equal(r.status, 0, r.stderr);
    return r.stdout.trim();
  };
  const write = (path, text) => { mkdirSync(join(root, path, '..'), { recursive: true }); writeFileSync(join(root, path), text); };
  const commit = (path, text) => { write(path, text); git('add', '-A'); git('commit', '-qm', 'x'); return git('rev-parse', 'HEAD'); };
  git('init', '-q', '-b', 'main');
  return { root, git, write, commit };
};

test('notes have a known type and a text', () => {
  assert.deepEqual(parseNotes(log('- New [visual]: Campfire menu.', '- Internal: Faster checks.')), { problems: [], notes: [
    { type: 'New', tags: ['visual'], text: 'Campfire menu.' }, { type: 'Internal', tags: [], text: 'Faster checks.' }] });
  assert.deepEqual(problems('- Fixed [story] [visual]: A'), []);
  assert.equal(parseNotes('# A\r\n\r\n## Patch notes\r\n- New: A\r\n').notes[0].text, 'A');
  assert.equal(parseNotes('# old devlog').notes, null);
  for (const bad of ['- Added: A', '- new: A', '- New:', '- New: ', '- New [sound]: A', 'New: A', '- A']) assert.equal(problems(bad).length, 1, bad);
  assert.match(problems('', '<!-- - New: example -->')[0], /empty/);
  assert.match(problems('- New: A', '', '## Patch notes', '- Oops: B').join(), /one/);
  assert.equal(parseNotes(`${log('- New: A')}\n## Other\n- text`).notes.length, 1, 'the next heading ends the section');
});
test('a balance note shows the old and the new value', () => {
  for (const good of ['Greathammer damage: 40 → 46', 'Dodge cost: 25% → 20%', 'Speed 1.5 → 1.25 m/s', 'Armour −5 → +3', 'Stamina cost: 25 per swing → 20 per swing', 'Combo x2 → x3', '40 stamina points → 46',
    'Damage 10–12 → 12–14', 'Regen 20 per 10 s → 10 per 10 s', 'Crit ×1.5 → ×2', 'Price $40 → $46', 'Souls 1 → 1 000', 'Damage 40 → 40, range 3 → 5', 'Cost 1,5 → 1,25', 'Armour 5 → −5', 'Damage 40 → 46. Reason: too weak', 'Stage 2: damage 40 → 46: fewer hits']) assert.deepEqual(problems(`- Changed [balance]: ${good}`), [], good);
  for (const bad of ['Greathammer hits harder', 'Damage 40', 'Damage → 46', 'Damage 40 to 46', 'Damage 40 → 40', 'Damage: 40 → 40.0', 'Damage 40 → more']) for (const type of ['Changed', 'Fixed', 'Internal']) assert.match(problems(`- ${type} [balance]: ${bad}`)[0] ?? '', /old and new value/, `${type} ${bad}`);
  assert.deepEqual(problems('- New [balance]: Bloodmoss heals 40%.'), [], 'a new thing has no old value');
});
test('new devlogs need notes, old ones do not', () => {
  const file = (text, status = 'added', path = 'docs/devlog/2027-01-01-1-a.md') => ({ path, status, patch: `+++ b/x\n@@ -0,0 +1 @@\n${text.split('\n').map((l) => `+${l}`).join('\n')}` });
  assert.deepEqual(missingNotes([file(log('- New: A'))]), []);
  assert.match(missingNotes([file('# A')]).join(), /2027-01-01-1-a\.md.*Patch notes/);
  assert.equal(missingNotes([file('# A\n<!--\n## Patch notes\n- New: A\n-->')]).length, 1, 'a comment is not a note');
  assert.deepEqual(missingNotes([file('# A', 'modified'), file('# A', 'added', 'docs/devlog/_new.md'), file('# A', 'added', 'docs/specs/a.md')]), []);
});
test('a broken note fails the document check', () => {
  const { root, write } = repo();
  write('docs/devlog/2027-01-01-1-a.md', log('- New: A'));
  write('docs/devlog/2027-01-01-0-old.md', '# old');
  write('docs/devlog/_template.md', log('- X: '));
  assert.deepEqual(docProblems(root), []);
  write('docs/devlog/2027-01-01-1-a.md', log('- New: A').replace('\n\n## ', '\n\n**Ismert hiányok:**\n\n## '));
  assert.match(docProblems(root).join(), /empty section "Ismert hiányok"/, 'the last label before the notes');
  write('docs/devlog/2027-01-01-1-a.md', log('- Oops: A'));
  assert.match(docProblems(root).join(), /1-a\.md: .*Oops/);
  rmSync(root, { recursive: true, force: true });
});
test('the page is newest first, grouped, with internal notes last', () => {
  const entry = (date, issue, ...lines) => ({ date, issue, notes: parseNotes(log(...lines)).notes });
  const page = render([entry('2027-01-01', 2, '- New: Old'), entry('2027-01-02', 9, '- Internal: Tool', '- Fixed: Bug', '- New: Sword'), entry('2027-01-02', 10, '- New [story]: Hero'), entry('2027-01-03', 11, '- Internal: Only')]);
  const order = ['## 2027-01-03', 'Only', '## 2027-01-02', '### New', '- [story] Hero (#10)', '- Sword (#9)', '### Fixed', '- Bug (#9)', '### Internal', '- Tool (#9)', '## 2027-01-01', '- Old (#2)'];
  let at = 0;
  for (const part of order) {
    const next = page.indexOf(part, at);
    assert.ok(next >= 0, `${part} is missing or too early:\n${page}`);
    at = next + part.length;
  }
  assert.equal(page.match(/## 2027-01-02/g).length, 1);
});
test('the script writes an ignored file', () => {
  const { root, git, write } = repo();
  cpSync(join(ROOT, 'tools/lib'), join(root, 'tools/lib'), { recursive: true });
  cpSync(join(ROOT, 'tools/patch-notes.mjs'), join(root, 'tools/patch-notes.mjs'));
  cpSync(join(ROOT, '.gitignore'), join(root, '.gitignore'));
  write('docs/devlog/2027-01-02-3-a.md', log('- New: Menu'));
  write('docs/devlog/2027-01-01-0-old.md', '# old');
  const run = (...args) => spawnSync(process.execPath, ['tools/patch-notes.mjs', ...args], { cwd: root, encoding: 'utf8' });
  assert.equal(run().status, 0);
  assert.match(readFileSync(join(root, 'PATCH_NOTES.md'), 'utf8'), /- Menu \(#3\)/);
  assert.ok(!git('status', '--porcelain').includes('PATCH_NOTES'), 'committing it would make parallel PRs conflict');
  write('docs/devlog/2027-01-02-3-a.md', log('- Oops: Menu'));
  const bad = run();
  assert.ok(bad.status === 1 && /Oops/.test(bad.stdout) && !bad.stderr, bad.stdout + bad.stderr);
  rmSync(root, { recursive: true, force: true });
});
test('check-docs asks for the notes of a new devlog', () => {
  const { root, git, write, commit } = repo();
  for (const path of ['tools/lib', 'tools/check-docs.mjs']) cpSync(join(ROOT, path), join(root, path), { recursive: true });
  commit('docs/devlog/2027-01-01-0-old.md', '# old');
  git('branch', 'base');
  const run = () => spawnSync(process.execPath, ['tools/check-docs.mjs', '--base', 'base'], { cwd: root, encoding: 'utf8' });
  commit('docs/devlog/2027-01-02-3-a.md', '# A');
  const bad = run();
  assert.ok(bad.status === 1 && /3-a\.md.*Patch notes/.test(bad.stdout), bad.stdout + bad.stderr);
  write('docs/devlog/2027-01-02-3-a.md', log('- New: A'));
  assert.equal(run().status, 0);
  rmSync(root, { recursive: true, force: true });
});
test('a session sees each merged note once', () => {
  const { root, git, commit } = repo();
  const take = (from = root) => { const { lines, save } = newNotes(from); save(); return lines; };
  const main = () => git('update-ref', 'refs/remotes/origin/main', 'HEAD');
  commit('docs/devlog/2027-01-01-1-a.md', log('- New: First'));
  main();
  assert.deepEqual(take(), [], 'the first session only remembers where it is');
  assert.deepEqual(take(), []);
  commit('docs/devlog/2027-01-02-2-b.md', log('- New: Plain', '- New [visual]: Second'));
  assert.deepEqual(take(), [], 'not on main yet');
  main();
  const expected = ['New: [visual] Second (#2)', 'New: Plain (#2)'];
  assert.deepEqual(newNotes(root).lines, expected, 'marked notes first');
  assert.deepEqual(newNotes(root).lines, expected, 'nothing is lost before it is saved');
  const other = `${root}-other`;
  git('worktree', 'add', '-q', '-b', 'other', other);
  assert.deepEqual(take(other), expected);
  assert.deepEqual(take(), [], 'worktrees share the position');
  commit('docs/devlog/2027-01-02-3-c.md', '# no notes');
  commit('docs/devlog/2027-01-01-1-a.md', log('- New: First, reworded'));
  main();
  assert.deepEqual(take(), [], 'an edited entry is not new');
  writeFileSync(join(root, '.git/patch-notes-seen'), 'not a commit');
  assert.deepEqual(take(), [], 'a lost position starts again');
  git('update-ref', '-d', 'refs/remotes/origin/main');
  assert.deepEqual(take(), []);
  git('worktree', 'remove', '--force', other);
  rmSync(root, { recursive: true, force: true });
});
test('the session hook fetches and shows merged notes', () => {
  const { root, git, commit } = repo();
  for (const path of ['tools/lib', '.claude/hooks']) cpSync(join(ROOT, path), join(root, path), { recursive: true });
  commit('docs/devlog/2027-01-01-1-a.md', log('- New: First'));
  const remote = `${root}-remote`;
  git('clone', '-q', '--bare', root, remote);
  git('remote', 'add', 'origin', remote);
  const run = () => { const r = spawnSync(process.execPath, ['.claude/hooks/session-start.mjs'], { cwd: root, encoding: 'utf8' }); assert.equal(r.status, 0, r.stderr); return r.stdout; };
  assert.doesNotMatch(run(), /First/);
  // The other developer merges: only the remote knows about it.
  commit('docs/devlog/2027-01-02-2-b.md', log('- Changed [balance]: Damage 40 → 46'));
  git('push', '-q', remote, 'HEAD:refs/heads/main');
  git('update-ref', 'refs/remotes/origin/main', 'HEAD~1');
  const seen = join(root, '.git/patch-notes-seen');
  const before = readFileSync(seen, 'utf8');
  rmSync(seen);
  mkdirSync(seen);
  assert.match(run(), /Ág: main/, 'a broken position file does not hide the rest');
  rmSync(seen, { recursive: true });
  writeFileSync(seen, before);
  assert.match(run(), /\[balance\] Damage 40 → 46 \(#2\)/);
  assert.doesNotMatch(run(), /Damage/);
  git('remote', 'set-url', 'origin', `${root}-gone`);
  assert.match(run(), /Ág: main/, 'works offline');
  rmSync(remote, { recursive: true, force: true });
  rmSync(root, { recursive: true, force: true });
});
