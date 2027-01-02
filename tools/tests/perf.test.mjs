import assert from 'node:assert/strict';
import { test } from 'node:test';
import { perfResult, readSwitches } from '../lib/perf.mjs';

const out = 'DEVICE card, 1920 x 1080\nPERF res://a.tscn 310 1.500 2.250 400\r\nPERF res://b.tscn 20 0.700 0.900 900\n';
const scenes = ['res://a.tscn', 'res://b.tscn'];

test('reads every scene', () => {
  const { rows, problems } = perfResult(out, { scenes });
  assert.deepEqual(rows[0], { scene: 'res://a.tscn', load: 310, median: 1.5, p95: 2.25, fps: 400 });
  assert.equal(rows.length, 2);
  assert.deepEqual(problems, []);
});

test('the limit applies to p95 and may be reached exactly', () => {
  assert.deepEqual(perfResult(out, { scenes, maxGpu: 2.25 }).problems, []);
  assert.match(perfResult(out, { scenes, maxGpu: 2 }).problems.join(), /a\.tscn: p95 is 2\.25 ms/);
});

test('a missing scene, no measured time and a runtime error are failures', () => {
  assert.match(perfResult(out, { scenes: [...scenes, 'res://c.tscn'] }).problems.join(), /c\.tscn was not measured/);
  assert.match(perfResult('PERF res://a.tscn 1 0.000 0.000 60\n', { scenes: ['res://a.tscn'] }).problems.join(), /no time/);
  assert.match(perfResult(`${out}SCRIPT ERROR: broken\n`, { scenes }).problems.join(), /runtime errors/);
});

test('a path with a space is read', () => {
  assert.equal(perfResult('PERF res://a b.tscn 1 1.000 1.000 60\n', { scenes: ['res://a b.tscn'] }).rows[0].scene, 'res://a b.tscn');
});

test('a wrong switch is never skipped silently', () => {
  const known = ['scene', 'max-gpu'];
  assert.deepEqual(readSwitches(['--scene', 'a', '--max-gpu', '8'], known), { scene: 'a', 'max-gpu': '8' });
  for (const argv of [['--max-gpu=1'], ['--max-gpu'], ['--max-gpu', '--scene', 'a'], ['--scene', 'a', '--scene', 'b'], ['--maxgpu', '1'], ['a']]) {
    assert.throws(() => readSwitches(argv, known), undefined, argv.join(' '));
  }
});
