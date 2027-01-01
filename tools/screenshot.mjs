#!/usr/bin/env node
// node tools/screenshot.mjs --scene res://scenes/main.tscn [--frames 60] [--name main]
import { existsSync, mkdirSync, rmSync } from 'node:fs';
import { join } from 'node:path';
import { GAME, option, ROOT, runGodot } from './lib/common.mjs';

const scene = option('scene', 'res://scenes/main.tscn');
const name = option('name', scene.split('/').pop().replace('.tscn', ''));
const dir = join(ROOT, '.qa');
const out = join(dir, `${name}.png`);
mkdirSync(dir, { recursive: true });
rmSync(out, { force: true });
const r = await runGodot(['--path', GAME, '--resolution', '1280x720', '-s', 'res://tools/capture.gd', '--',
  `--scene=${scene}`, `--frames=${option('frames', '60')}`, `--out=${out.replaceAll('\\', '/')}`], { timeoutMs: 60_000 });
const errors = r.out.split(/\r?\n/).filter((l) => /ERROR/.test(l));
if (errors.length) console.log(errors.slice(0, 20).join('\n'));
if (r.code !== 0 || !existsSync(out)) {
  console.log(`RESULT: FAIL - no screenshot (exit ${r.code}${r.timedOut ? ', timeout' : ''})`);
  process.exit(1);
}
console.log(`screenshot: ${out}\nRESULT: ${errors.length ? 'FAIL - runtime errors' : 'PASS'}`);
process.exit(errors.length ? 1 : 0);
