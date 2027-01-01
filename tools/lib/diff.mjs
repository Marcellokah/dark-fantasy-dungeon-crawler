import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { git, ROOT } from './common.mjs';

/** Changed files since `base` (committed, staged and unstaged, plus untracked). */
export function localChanges(base, cwd) {
  const opt = cwd ? { cwd } : {};
  const from = git(['merge-base', base, 'HEAD'], opt).trim();
  const parts = git(['diff', '--name-status', '-z', '-M', from], opt).split('\0');
  const files = [];
  for (let i = 0; i < parts.length - 1;) {
    const code = parts[i++][0];
    const previous = code === 'R' || code === 'C' ? parts[i++] : undefined;
    const path = parts[i++];
    const status = { A: 'added', D: 'removed', R: 'renamed', C: 'added' }[code] ?? 'modified';
    const patch = git(['diff', '-M', from, '--', ...(previous ? [previous] : []), path], opt);
    files.push({ path, previous: code === 'R' ? previous : undefined, status, patch });
  }
  for (const path of git(['ls-files', '--others', '--exclude-standard', '-z'], opt).split('\0').filter(Boolean)) {
    files.push({ path, status: 'added', patch: readFileSync(join(cwd ?? ROOT, path), 'utf8').split('\n').map((l) => `+${l}`).join('\n') });
  }
  return files;
}
