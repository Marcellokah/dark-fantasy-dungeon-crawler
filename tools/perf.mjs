#!/usr/bin/env node
// node tools/perf.mjs --scene res://a.tscn[,res://b.tscn] [--max-gpu 8] [--frames 240] [--warm-up 120] [--resolution 1920x1080]
// Loading time, GPU time per frame and FPS. Run it alone: anything else using the graphics card spoils the numbers.
// Windows may hold FPS at the refresh rate of the screen, so compare GPU times, not FPS.
// --max-gpu: FAIL when 5% of the frames need more milliseconds than this.
import { GAME, option, runGodot } from './lib/common.mjs';
import { perfResult } from './lib/perf.mjs';

const stop = (text, code = 1) => { console.log(`RESULT: ${text}`); process.exit(code); };
const scenes = (option('scene') ?? '').split(',').filter(Boolean);
const number = (name, fallback) => { const v = option(name); return v === undefined ? fallback : Number(v); };
const [frames, warmUp, maxGpu] = [number('frames', 240), number('warm-up', 120), number('max-gpu', undefined)];
const resolution = option('resolution', '1920x1080');
if (!scenes.length || !scenes.every((s) => s.startsWith('res://'))) stop('usage: node tools/perf.mjs --scene res://<scene>.tscn[,res://…]', 2);
if (!Number.isInteger(frames) || frames < 1 || !Number.isInteger(warmUp) || warmUp < 0 || (maxGpu !== undefined && !(maxGpu > 0)) || !/^\d+x\d+$/.test(resolution)) stop('FAIL - a number is wrong', 2);

const r = await runGodot(['--path', GAME, '--resolution', resolution, '-s', 'res://tools/measure.gd', '--',
  `--scenes=${scenes.join(',')}`, `--frames=${frames}`, `--warm-up=${warmUp}`], { timeoutMs: 60_000 + scenes.length * 30_000 });
const { rows, problems } = perfResult(r.out, { scenes, maxGpu });
if (r.code !== 0) problems.push(`Godot stopped with ${r.code}${r.timedOut ? ' (timeout)' : ''}`);
console.log(r.out.match(/^DEVICE .*$/m)?.[0] ?? 'DEVICE unknown');
for (const { scene, load, median, p95, fps } of rows) console.log(`${scene}: load ${load} ms, gpu median ${median.toFixed(2)} ms, p95 ${p95.toFixed(2)} ms, ${fps} fps`);
if (problems.length) console.log(r.out.split(/\r?\n/).filter((l) => /ERROR/.test(l)).slice(0, 20).join('\n'));
stop(problems.length ? `FAIL - ${problems.join('; ')}` : 'PASS', problems.length ? 1 : 0);
