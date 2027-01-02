#!/usr/bin/env node
// node tools/screenshot.mjs --scene res://scenes/main.tscn [--frames 60] [--name main]
// A chosen moment, view and time:
//   --set <node>:<property>=<value>   set before the scene starts and again right after, may be repeated. The node is a path from the root of the
//                                     scene ("." is the root), the value is written as in GDScript: 0.7, true, Vector3(1,2,3),
//                                     colours with four numbers: Color(1,0.5,0.2,1)
//   --camera x,y,z --look-at x,y,z    take the picture from here, with the lens of the scene's own camera
//   --fixed-fps 60                    game time follows the frames, not the clock: 120 frames are always 2 seconds
// The flight of the menu: --scene res://scenes/menu/menu_world.tscn --set Camera:flight=0.7
import { existsSync, mkdirSync, rmSync } from 'node:fs';
import { join } from 'node:path';
import { GAME, ROOT, runGodot } from './lib/common.mjs';
import { screenshotCall } from './lib/screenshot.mjs';

let call;
try { call = screenshotCall(process.argv.slice(2)); } catch (e) { console.log(`RESULT: FAIL - ${e.message}`); process.exit(2); }
const dir = join(ROOT, '.qa');
const out = join(dir, `${call.name}.png`);
mkdirSync(dir, { recursive: true });
rmSync(out, { force: true });
const r = await runGodot(['--path', GAME, '--resolution', '1280x720', ...call.engine, '-s', 'res://tools/capture.gd', '--',
  ...call.user, `--out=${out.replaceAll('\\', '/')}`], { timeoutMs: 60_000 });
const lines = r.out.split(/\r?\n/);
const errors = lines.filter((l) => /ERROR/.test(l));
for (const note of lines.filter((l) => l.startsWith('NOTE '))) console.log(note);
if (errors.length) console.log(errors.slice(0, 20).join('\n'));
if (r.code !== 0 || !existsSync(out)) {
  console.log(`RESULT: FAIL - no screenshot (exit ${r.code}${r.timedOut ? ', timeout' : ''})`);
  process.exit(1);
}
console.log(`screenshot: ${out}\nRESULT: ${errors.length ? 'FAIL - runtime errors' : 'PASS'}`);
process.exit(errors.length ? 1 : 0);
