#!/usr/bin/env node
// node tools/patch-notes.mjs    writes PATCH_NOTES.md from the devlog entries
import { writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { ROOT } from './lib/common.mjs';
import { readEntries, render } from './lib/patch-notes.mjs';

try {
  const entries = readEntries(ROOT);
  writeFileSync(join(ROOT, 'PATCH_NOTES.md'), render(entries));
  console.log(`RESULT: PASS - PATCH_NOTES.md written from ${entries.length} devlog entries`);
} catch (e) {
  console.log(`RESULT: FAIL - ${e.message}`);
  process.exit(1);
}
