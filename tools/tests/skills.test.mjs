import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { test } from 'node:test';
import { git, ROOT } from '../lib/common.mjs';

// An ignore rule once kept /build out of the repository while it worked on one machine.
test('every command named in CLAUDE.md is in the repository', () => {
  const commands = new Set([...readFileSync(join(ROOT, 'CLAUDE.md'), 'utf8').matchAll(/`\/([a-z][a-z-]*)[ `]/g)].map(([, name]) => name));
  for (const name of ['idea', 'plan', 'build', 'story', 'optimize']) assert.ok(commands.has(name), `/${name} is not in CLAUDE.md`);
  for (const name of commands) {
    const file = `.claude/skills/${name}/SKILL.md`;
    assert.ok(git(['ls-files', '--', file]).trim(), `${file} is not tracked`);
    assert.equal(git(['check-ignore', '--no-index', '--', file], { allowFail: true }), '', `${file} is ignored`);
  }
});
