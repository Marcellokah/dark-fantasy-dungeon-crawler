#!/usr/bin/env node
// node tools/perf.mjs --scene res://a.tscn[,res://b.tscn] [--max-gpu 8] [--frames 240] [--warm-up 120] [--resolution 1920x1080]
// Loading time, GPU time per frame and FPS. Run it alone: anything else using the graphics card spoils the numbers.
// Windows may hold FPS at the refresh rate of the screen, so compare GPU times, not FPS.
// --max-gpu: FAIL when 5% of the frames need more milliseconds than this.
import { GAME, runGodot } from './lib/common.mjs';
import { perfResult, readSwitches } from './lib/perf.mjs';

const stop = (text, code = 1) => { console.log(`RESULT: ${text}`); process.exit(code); };
let given;
try { given = readSwitches(process.argv.slice(2), ['scene', 'frames', 'warm-up', 'max-gpu', 'resolution']); } catch (e) { stop(`FAIL - ${e.message}`, 2); }
const scenes = (given.scene ?? '').split(',').filter(Boolean);
const [frames, warmUp] = [Number(given.frames ?? 240), Number(given['warm-up'] ?? 120)];
const maxGpu = given['max-gpu'] === undefined ? undefined : Number(given['max-gpu']);
const resolution = given.resolution ?? '1920x1080';
if (!scenes.length || !scenes.every((s) => s.startsWith('res://'))) stop('usage: node tools/perf.mjs --scene res://<scene>.tscn[,res://…]', 2);
if (!Number.isInteger(frames) || frames < 1 || !Number.isInteger(warmUp) || warmUp < 0 || (maxGpu !== undefined && !(maxGpu > 0)) || !/^\d+x\d+$/.test(resolution)) stop('FAIL - a number is wrong', 2);

// One Godot for each scene: in a shared one the second scene would load faster from the cache.
let out = '';
const stopped = [];
for (const scene of scenes) {
  const r = await runGodot(['--path', GAME, '--resolution', resolution, '-s', 'res://tools/measure.gd', '--',
    `--scene=${scene}`, `--frames=${frames}`, `--warm-up=${warmUp}`], { timeoutMs: 90_000 });
  out += `${r.out}\n`;
  if (r.code !== 0) stopped.push(`${scene}: Godot stopped with ${r.code}${r.timedOut ? ' (timeout)' : ''}`);
}
const { rows, problems } = perfResult(out, { scenes, maxGpu });
problems.push(...stopped);
console.log(out.match(/^DEVICE .*$/m)?.[0] ?? 'DEVICE unknown');
for (const { scene, load, median, p95, fps } of rows) console.log(`${scene}: load ${load} ms, gpu median ${median.toFixed(2)} ms, p95 ${p95.toFixed(2)} ms, ${fps} fps`);
if (problems.length) console.log(out.split(/\r?\n/).filter((l) => /ERROR/.test(l)).slice(0, 20).join('\n'));
stop(problems.length ? `FAIL - ${problems.join('; ')}` : 'PASS', problems.length ? 1 : 0);
