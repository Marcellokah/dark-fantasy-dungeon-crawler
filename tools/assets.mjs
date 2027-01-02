#!/usr/bin/env node
// node tools/assets.mjs check <png...> [--size 16x16] [--alpha] [--max-colors 16] [--pixel-art]
// node tools/assets.mjs sheet <png...> [--out .qa/sheet.png] [--columns 4] [--cell 192]
// node tools/assets.mjs crop <png> --area 100,50,320,180 [--zoom 4] [--out .qa/crop.png]   a part of the image, enlarged without blur
// node tools/assets.mjs measure <png...> [--area 0,0,1280,240]   average colour and brightness (0-1)
import { globSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname } from 'node:path';
import { parseArgs } from 'node:util';
import { assetProblems, contactSheet, crop, inspect, measure, parseArea } from './lib/assets.mjs';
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
      out: { type: 'string' }, columns: { type: 'string' }, cell: { type: 'string' }, area: { type: 'string' }, zoom: { type: 'string' },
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
const OPTIONS = {
  check: ['size', 'alpha', 'max-colors', 'pixel-art'], sheet: ['out', 'columns', 'cell'],
  crop: ['area', 'zoom', 'out'], measure: ['area'],
};
if (!Object.hasOwn(OPTIONS, mode ?? '') || !files.length) fail('usage: node tools/assets.mjs check|sheet|crop|measure <png...>');
const foreign = Object.keys(values).filter((name) => !OPTIONS[mode].includes(name));
if (foreign.length) fail(`${mode} does not use --${foreign.join(', --')}`);
if (mode === 'crop' && (files.length !== 1 || values.area === undefined)) fail('crop needs one file and --area x,y,width,height');
if (values.size !== undefined && !/^[1-9]\d*x[1-9]\d*$/.test(values.size)) fail('--size must look like 16x16');
const rules = { size: values.size, alpha: values.alpha, maxColors: count('max-colors', values['max-colors'], 1e9), pixelArt: values['pixel-art'] };
const layout = { columns: count('columns', values.columns, 64), cell: count('cell', values.cell, 1024) };
const zoom = count('zoom', values.zoom ?? '4', 64);
const out = values.out ?? `.qa/${mode}.png`;

const images = [];
let failed = 0;
for (const file of files) {
  let problems;
  let summary = '';
  try {
    const image = decodePng(readFileSync(file));
    if (mode === 'crop' || mode === 'measure') {
      const area = parseArea(values.area, image);
      if (mode === 'crop') images.push(crop(image, area, zoom));
      else {
        const m = measure(image, area);
        const hex = m.color.map((v) => v.toString(16).padStart(2, '0')).join('');
        summary = ` area=${area.x},${area.y},${area.width},${area.height} colour=#${hex} brightness=${m.brightness.toFixed(3)} (${m.darkest.toFixed(3)}-${m.brightest.toFixed(3)})`;
      }
      console.log(`PASS ${file}${summary}`);
      continue;
    }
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
if (mode === 'sheet' || mode === 'crop') {
  try {
    const png = encodePng(mode === 'sheet' ? contactSheet(images, layout) : images[0]);
    mkdirSync(dirname(out), { recursive: true });
    writeFileSync(out, png);
  } catch (error) {
    fail(`cannot write the ${mode}: ${error.message}`);
  }
  console.log(`${mode}: ${out}`);
}
console.log('RESULT: PASS');
