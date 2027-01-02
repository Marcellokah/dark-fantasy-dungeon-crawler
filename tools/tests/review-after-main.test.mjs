import assert from 'node:assert/strict';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { test } from 'node:test';
import { git as run } from '../lib/common.mjs';
import { unreviewed } from '../lib/review.mjs';

/** A repository with main and a PR branch. own.txt is the PR's file, other.txt belongs to main. */
function repo(t) {
  const cwd = mkdtempSync(join(tmpdir(), 'review-'));
  t.after(() => rmSync(cwd, { recursive: true, force: true, maxRetries: 5 }));
  const git = (args) => run(['-c', 'user.name=t', '-c', 'user.email=t@example.com', '-c', 'commit.gpgsign=false', '-c', 'core.autocrlf=false', ...args], { cwd });
  // The message differs each time: equal commits made in one second would be the same commit.
  let count = 0;
  const commit = (files) => {
    for (const [name, text] of Object.entries(files)) text === null ? git(['rm', '-q', name]) : (mkdirSync(dirname(join(cwd, name)), { recursive: true }), writeFileSync(join(cwd, name), text));
    git(['add', '-A']);
    git(['commit', '-q', '-m', `change ${++count}`]);
    return git(['rev-parse', 'HEAD']).trim();
  };
  git(['init', '-q', '-b', 'main']);
  commit({ 'other.txt': 'a\n', 'shared.txt': '1\n2\n3\n4\n5\n6\n7\n8\n9\n' });
  git(['switch', '-q', '-c', 'pr']);
  return {
    git, commit,
    onMain: (files) => { git(['switch', '-q', 'main']); const c = commit(files); git(['switch', '-q', 'pr']); return c; },
    merge: () => { git(['merge', '-q', '--no-edit', 'main']); return git(['rev-parse', 'HEAD']).trim(); },
    late: (reviewed) => unreviewed(git, { reviewed, head: 'HEAD', main: 'main' }),
  };
}

test('merging main in needs no new review', (t) => {
  const r = repo(t);
  const reviewed = r.commit({ 'own.txt': 'mine\n' });
  r.onMain({ 'other.txt': 'b\n', 'new.txt': 'n\n' });
  r.merge();
  assert.deepEqual(r.late(reviewed), []);
});

test('main moving on after the merge changes nothing', (t) => {
  const r = repo(t);
  const reviewed = r.commit({ 'own.txt': 'mine\n' });
  r.onMain({ 'other.txt': 'b\n' });
  r.merge();
  r.onMain({ 'other.txt': 'c\n' });
  assert.deepEqual(r.late(reviewed), []);
});

test('a change of the PR next to the merge is found', (t) => {
  const r = repo(t);
  const reviewed = r.commit({ 'own.txt': 'mine\n' });
  r.onMain({ 'other.txt': 'b\n' });
  r.merge();
  r.commit({ 'own.txt': 'changed\n', 'late.txt': 'late\n', 'other.txt': 'edited\n' });
  assert.deepEqual(r.late(reviewed).sort(), ['late.txt', 'other.txt', 'own.txt']);
});

test('a file that both sides changed needs a review', (t) => {
  const r = repo(t);
  const reviewed = r.commit({ 'shared.txt': 'PR\n2\n3\n4\n5\n6\n7\n8\n9\n' });
  r.onMain({ 'shared.txt': '1\n2\n3\n4\n5\n6\n7\n8\nMAIN\n' });
  r.merge();
  assert.deepEqual(r.late(reviewed), ['shared.txt']);
});

test('taking back a reviewed change to the version of main needs a review', (t) => {
  const r = repo(t);
  const reviewed = r.commit({ 'other.txt': 'fixed\n' });
  r.commit({ 'other.txt': 'a\n' });
  assert.deepEqual(r.late(reviewed), ['other.txt']);
});

test('a file the PR removed and the merge brought back needs a review', (t) => {
  const r = repo(t);
  r.commit({ 'hall.txt': 'white\n' });
  const reviewed = r.commit({ 'hall.txt': null, 'own.txt': 'mine\n' });
  r.onMain({ 'hall.txt': 'white\n' });
  r.merge();
  assert.deepEqual(r.late(reviewed), ['hall.txt']);
});

test('the development log may still change', (t) => {
  const r = repo(t);
  const reviewed = r.commit({ 'own.txt': 'mine\n' });
  r.commit({ 'docs/devlog/a.md': 'note\n' });
  assert.deepEqual(r.late(reviewed), []);
  r.commit({ 'docs/plan.md': 'note\n' });
  assert.deepEqual(r.late(reviewed), ['docs/plan.md']);
});

test('a merge that keeps the PR version over a fix of main needs a review', (t) => {
  const r = repo(t);
  const reviewed = r.commit({ 'shared.txt': 'PR\n' });
  r.onMain({ 'shared.txt': 'FIX\n' });
  r.git(['merge', '-q', '--no-edit', '-X', 'ours', 'main']);
  assert.equal(r.git(['show', 'HEAD:shared.txt']), 'PR\n');
  assert.deepEqual(r.late(reviewed), ['shared.txt']);
});

test('a merge that drops a new file of main needs a review', (t) => {
  const r = repo(t);
  const reviewed = r.commit({ 'own.txt': 'mine\n' });
  r.onMain({ 'new.txt': 'n\n' });
  r.merge();
  r.commit({ 'new.txt': null });
  assert.deepEqual(r.late(reviewed), ['new.txt']);
});

test('a PR built on another one needs a review when that one lands', (t) => {
  const r = repo(t);
  r.commit({ 'shared.txt': 'first PR\n', 'árnyék fal.txt': 'first\n' });
  const reviewed = r.commit({ 'shared.txt': 'second PR\n', 'árnyék fal.txt': 'second\n' });
  r.onMain({ 'shared.txt': 'first PR\n', 'árnyék fal.txt': 'first\n' }); // squash merge
  r.git(['merge', '-q', '--no-edit', '-X', 'ours', 'main']);
  assert.deepEqual(r.late(reviewed).sort(), ['shared.txt', 'árnyék fal.txt']);
});

test('bringing back what main took back needs a review', (t) => {
  const r = repo(t);
  r.onMain({ 'shared.txt': 'good\n' });
  r.merge();
  r.onMain({ 'shared.txt': 'bad\n' });
  r.merge();
  const reviewed = r.commit({ 'shared.txt': 'bad, extended\n' });
  r.onMain({ 'shared.txt': 'good\n' });
  r.git(['merge', '-q', '--no-edit', '-X', 'ours', 'main']);
  assert.deepEqual(r.late(reviewed), ['shared.txt']);
});

test('a fix the PR tried and dropped, then landed on main, needs a review', (t) => {
  const r = repo(t);
  r.commit({ 'shared.txt': 'fix\n' });
  const reviewed = r.commit({ 'shared.txt': 'old, edited\n' });
  r.onMain({ 'shared.txt': 'fix\n' });
  r.git(['merge', '-q', '--no-edit', '-X', 'ours', 'main']);
  assert.deepEqual(r.late(reviewed), ['shared.txt']);
});

test('a file that main removed and the PR kept needs a review', (t) => {
  const r = repo(t);
  const reviewed = r.commit({ 'own.txt': 'mine\n' });
  r.onMain({ 'other.txt': null });
  r.merge();
  r.commit({ 'other.txt': 'a\n' });
  assert.deepEqual(r.late(reviewed), ['other.txt']);
});
