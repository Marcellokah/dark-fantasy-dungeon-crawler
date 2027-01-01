#!/usr/bin/env node
// node tools/assets.mjs check <png...> [--size 16x16] [--alpha] [--max-colors 16] [--pixel-art]
// node tools/assets.mjs sheet <png...> [--out .qa/sheet.png] [--columns 4] [--cell 192]
import { globSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname } from 'node:path';
import { parseArgs } from 'node:util';
import { assetProblems, contactSheet, inspect } from './lib/assets.mjs';
import { decodePng, encodePng } from './lib/png.mjs';

function fail(message) {
  console.log(`RESULT: FAIL - ${message}`);
  process.exit(1);
}
function count(name, value, max) {
  if (value === undefined) return undefined;
  if (!/^[1-9]\d*$/.test(value) || Number(value) > max) fail(`--${name} must be a whole number from 1 to ${max}`);
  return Number(value);
}

let args;
try {
  args = parseArgs({
    allowPositionals: true,
    options: {
      size: { type: 'string' }, alpha: { type: 'boolean' }, 'max-colors': { type: 'string' }, 'pixel-art': { type: 'boolean' },
      out: { type: 'string', default: '.qa/sheet.png' }, columns: { type: 'string', default: '4' }, cell: { type: 'string', default: '192' },
    },
  });
} catch (error) {
  fail(error.message);
}
const { values } = args;
const [mode, ...patterns] = args.positionals;
// PowerShell passes * through, so it is expanded here.
const files = patterns.flatMap((pattern) => {
  if (!pattern.includes('*')) return pattern;
  const found = globSync(pattern.replaceAll('\\', '/')).sort();
  if (!found.length) fail(`no file matches ${pattern}`);
  return found;
});
if (!['check', 'sheet'].includes(mode) || !files.length) fail('usage: node tools/assets.mjs check|sheet <png...>');
if (values.size !== undefined && !/^[1-9]\d*x[1-9]\d*$/.test(values.size)) fail('--size must look like 16x16');
const rules = { size: values.size, alpha: values.alpha, maxColors: count('max-colors', values['max-colors'], 1e9), pixelArt: values['pixel-art'] };
const layout = { columns: count('columns', values.columns, 64), cell: count('cell', values.cell, 1024) };

const images = [];
let failed = 0;
for (const file of files) {
  let problems;
  let summary = '';
  try {
    const image = decodePng(readFileSync(file));
    const facts = inspect(image);
    images.push(image);
    problems = mode === 'check' ? assetProblems(facts, rules) : [];
    summary = ` ${facts.width}x${facts.height} colours=${facts.colors} transparent=${facts.clear} scale=${facts.scale}`;
  } catch (error) {
    problems = [error.message];
  }
  if (problems.length) failed++;
  console.log(`${problems.length ? 'FAIL' : mode === 'sheet' ? `cell ${images.length}:` : 'PASS'} ${file}${summary}${problems.map((p) => `\n  - ${p}`).join('')}`);
}
if (failed) fail(`${failed} of ${files.length} file(s)`);
if (mode === 'sheet') {
  try {
    const sheet = encodePng(contactSheet(images, layout));
    mkdirSync(dirname(values.out), { recursive: true });
    writeFileSync(values.out, sheet);
  } catch (error) {
    fail(`cannot write the sheet: ${error.message}`);
  }
  console.log(`sheet: ${values.out}`);
}
console.log('RESULT: PASS');
