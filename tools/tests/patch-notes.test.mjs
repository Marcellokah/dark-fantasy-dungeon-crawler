import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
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
  assert.equal(parseNotes(`${log('- New: A')}\n## Other\n- text`).notes.length, 1, 'the next heading ends the section');
});
test('a balance note shows the old and the new value', () => {
  for (const good of ['Greathammer damage: 40 → 46', 'Dodge cost: 25% → 20%', 'Speed 1.5 → 1.25 m/s', 'Armour −5 → +3']) assert.deepEqual(problems(`- Changed [balance]: ${good}`), [], good);
  for (const bad of ['Greathammer hits harder', 'Damage 40', 'Damage → 46', 'Damage 40 to 46']) assert.match(problems(`- Changed [balance]: ${bad}`)[0], /old and new value/, bad);
  assert.deepEqual(problems('- New [balance]: Bloodmoss heals 40%.'), [], 'a new thing has no old value');
});
test('new devlogs need notes, old ones do not', () => {
  const file = (text, status = 'added', path = 'docs/devlog/2027-01-01-1-a.md') => ({ path, status, patch: `+++ b/x\n@@ -0,0 +1 @@\n${text.split('\n').map((l) => `+${l}`).join('\n')}` });
  assert.deepEqual(missingNotes([file(log('- New: A'))]), []);
  assert.match(missingNotes([file('# A')]).join(), /2027-01-01-1-a\.md.*Patch notes/);
  assert.deepEqual(missingNotes([file('# A', 'modified'), file('# A', 'added', 'docs/devlog/_new.md'), file('# A', 'added', 'docs/specs/a.md')]), []);
});
test('a broken note fails the document check', () => {
  const { root, write } = repo();
  write('docs/devlog/2027-01-01-1-a.md', log('- New: A'));
  write('docs/devlog/2027-01-01-0-old.md', '# old');
  write('docs/devlog/_template.md', log('- X: '));
  assert.deepEqual(docProblems(root), []);
  write('docs/devlog/2027-01-01-1-a.md', log('- Oops: A'));
  assert.match(docProblems(root).join(), /1-a\.md: .*Oops/);
  rmSync(root, { recursive: true, force: true });
});
test('the page is newest first, grouped, with internal notes last', () => {
  const entry = (date, issue, ...lines) => ({ date, issue, notes: parseNotes(log(...lines)).notes });
  const page = render([entry('2027-01-01', 2, '- New: Old'), entry('2027-01-02', 9, '- Internal: Tool', '- Fixed: Bug'), entry('2027-01-02', 10, '- New [story]: Hero'), entry('2027-01-03', 11, '- Internal: Only')]);
  const order = ['## 2027-01-03', 'Only', '## 2027-01-02', '### New', '- [story] Hero (#10)', '### Fixed', '- Bug (#9)', '### Internal', '- Tool (#9)', '## 2027-01-01', '- Old (#2)'];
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
test('a session sees each merged note once', () => {
  const { root, git, commit } = repo();
  const main = () => git('update-ref', 'refs/remotes/origin/main', 'HEAD');
  commit('docs/devlog/2027-01-01-1-a.md', log('- New: First'));
  main();
  assert.deepEqual(newNotes(root), [], 'the first session only remembers where it is');
  assert.deepEqual(newNotes(root), []);
  commit('docs/devlog/2027-01-02-2-b.md', log('- New [visual]: Second'));
  assert.deepEqual(newNotes(root), [], 'not on main yet');
  main();
  assert.deepEqual(newNotes(root), ['New: [visual] Second (#2)']);
  assert.deepEqual(newNotes(root), []);
  commit('docs/devlog/2027-01-02-3-c.md', '# no notes');
  main();
  assert.deepEqual(newNotes(root), []);
  writeFileSync(join(root, '.git/patch-notes-seen'), 'not a commit');
  assert.deepEqual(newNotes(root), [], 'a lost position starts again');
  git('update-ref', '-d', 'refs/remotes/origin/main');
  assert.deepEqual(newNotes(root), []);
  assert.ok(existsSync(join(root, '.git/patch-notes-seen')));
  rmSync(root, { recursive: true, force: true });
});
