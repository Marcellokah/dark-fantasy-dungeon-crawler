import assert from 'node:assert/strict';
import { test } from 'node:test';
import { screenshotCall } from '../lib/screenshot.mjs';

test('without switches the call is the old one', () => {
  assert.deepEqual(screenshotCall([]), { name: 'main', engine: [], user: ['--scene=res://scenes/main.tscn', '--frames=60'] });
  assert.deepEqual(screenshotCall(['--scene', 'res://a/b.tscn', '--frames', '5', '--name', 'x']), { name: 'x', engine: [], user: ['--scene=res://a/b.tscn', '--frames=5'] });
});
test('settings, view and fixed time are passed on', () => {
  const { engine, user } = screenshotCall(['--set', 'Camera:flight=0.7', '--set', 'A/B:text=a=b', '--camera', '-1,2,3.5', '--look-at', '0,0,0', '--fixed-fps', '30']);
  assert.deepEqual(engine, ['--fixed-fps', '30']);
  assert.deepEqual(user.slice(2), ['--set=Camera:flight=0.7', '--set=A/B:text=a=b', '--camera=-1,2,3.5', '--look-at=0,0,0']);
});
test('anything wrong is refused', () => {
  for (const [argv, why] of [
    [['--sett', 'A:b=1'], /unknown/], [['--frames', '5', '--frames', '6'], /twice/], [['--set'], /no value/],
    [['--set', 'flight=0.7'], /--set needs/], [['--set', 'A:b'], /--set needs/], [['--set', 'A:b='], /--set needs/], [['--set', ':b=1'], /--set needs/],
    [['--camera', '1,2,3'], /belong together/], [['--look-at', '1,2,3'], /belong together/],
    [['--camera', '1,2', '--look-at', '1,2,3'], /three numbers/], [['--camera', '1,2,3', '--look-at', '1,,3'], /three numbers/], [['--camera', '1,2,3', '--look-at', '1,2,3.0'], /same point/],
    [['--fixed-fps', '0'], /fixed-fps/], [['--frames', '0'], /frames/], [['--frames', 'x'], /frames/], [['--scene', 'a.tscn'], /res:/], [['--name', '../x'], /--name/],
  ]) assert.throws(() => screenshotCall(argv), why, argv.join(' '));
});
