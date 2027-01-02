// Pure part of tools/screenshot.mjs: checks the switches and builds the call of Godot.
import { readSwitches } from './perf.mjs';

const point = (text, name) => {
  const numbers = text.split(',').map((n) => (n.trim() === '' ? NaN : Number(n)));
  if (numbers.length !== 3 || !numbers.every(Number.isFinite)) throw new Error(`--${name} needs three numbers: x,y,z`);
  return numbers;
};
const whole = (text, name, min) => {
  if (!/^\d+$/.test(text) || Number(text) < min) throw new Error(`--${name} must be a whole number from ${min}`);
  return Number(text);
};

/** Throws on anything wrong, so a mistyped switch never gives a picture of something else. */
export function screenshotCall(argv) {
  const given = readSwitches(argv, ['scene', 'name', 'frames', 'fixed-fps', 'camera', 'look-at'], ['set']);
  const scene = given.scene ?? 'res://scenes/main.tscn';
  if (!scene.startsWith('res://')) throw new Error('--scene must start with res://');
  const name = given.name ?? scene.split('/').pop().replace('.tscn', '');
  if (!/^[\w.-]+$/.test(name)) throw new Error('--name may hold letters, digits, dot, dash and underscore');
  const user = [`--scene=${scene}`, `--frames=${whole(given.frames ?? '60', 'frames', 1)}`];
  for (const text of given.set) {
    if (!/^[^:=]+:[^=]+=./.test(text)) throw new Error(`--set needs <node>:<property>=<value>, got ${text}`);
    user.push(`--set=${text}`);
  }
  if (!given.camera !== !given['look-at']) throw new Error('--camera and --look-at belong together');
  if (given.camera) {
    const [from, to] = [point(given.camera, 'camera'), point(given['look-at'], 'look-at')];
    if (from.every((n, i) => n === to[i])) throw new Error('--camera and --look-at are the same point');
    user.push(`--camera=${from}`, `--look-at=${to}`);
  }
  return { name, engine: given['fixed-fps'] ? ['--fixed-fps', String(whole(given['fixed-fps'], 'fixed-fps', 1))] : [], user };
}
