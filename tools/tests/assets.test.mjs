import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { crc32, deflateSync } from 'node:zlib';
import { assetProblems, contactSheet, crop, inspect, measure, parseArea } from '../lib/assets.mjs';
import { ROOT } from '../lib/common.mjs';
import { decodePng, encodePng } from '../lib/png.mjs';

const RED = [200, 30, 30, 255];
const GREY = [90, 90, 90, 255];
const CLEAR = [0, 0, 0, 0];
const image = (rows) => ({ width: rows[0].length, height: rows.length, hasAlpha: true, rgba: Buffer.from(rows.flat(2)) });
const enlarge = (rows, n) => rows.flatMap((row) => Array(n).fill(row.flatMap((p) => Array(n).fill(p))));

/** Builds a PNG by hand, so the decoder is not only tested against our own encoder. */
function rawPng(width, height, depth, color, lines, extra = []) {
  const part = (type, body) => {
    const named = Buffer.concat([Buffer.from(type, 'latin1'), Buffer.from(body)]);
    const size = Buffer.alloc(4);
    const crc = Buffer.alloc(4);
    size.writeUInt32BE(body.length);
    crc.writeUInt32BE(crc32(named));
    return Buffer.concat([size, named, crc]);
  };
  const header = [0, 0, 0, width, 0, 0, 0, height, depth, color, 0, 0, 0];
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), part('IHDR', header), ...extra.map(([t, b]) => part(t, b)), part('IDAT', deflateSync(Buffer.from(lines))), part('IEND', [])]);
}

test('png survives a round trip', () => {
  const source = image([[RED, CLEAR], [GREY, [1, 2, 3, 128]]]);
  const copy = decodePng(encodePng(source));
  assert.deepEqual(copy.rgba, source.rgba);
  assert.equal(copy.hasAlpha, true);
});
test('every png filter is decoded', () => {
  // Three grey rows of 10 20 30, each written with another filter.
  const rows = { 1: [10, 10, 10], 2: [0, 0, 0], 3: [5, 5, 5], 4: [0, 0, 0] };
  const lines = [0, 10, 20, 30, ...[1, 2, 3, 4].flatMap((f) => [f, ...rows[f]])];
  const { rgba } = decodePng(rawPng(3, 5, 8, 0, lines));
  const grey = [...Array(15).keys()].map((i) => rgba[i * 4]);
  assert.deepEqual(grey, [...[10, 20, 30], ...[10, 20, 30], ...[10, 20, 30], ...[10, 20, 30], ...[10, 20, 30]]);
});
test('filters are decoded on uneven colour data', () => {
  const [width, height, back] = [7, 10, 3];
  const plain = [...Array(width * height * 3).keys()].map((i) => (i * i * 31 + i * 7) % 256);
  const at = (x, y) => (x < 0 || y < 0 ? 0 : plain[y * width * 3 + x]);
  const nearest = (a, b, c) => [a, b, c].map((v, i) => [Math.abs(a + b - c - v), i, v]).sort((p, q) => p[0] - q[0] || p[1] - q[1])[0][2];
  const lines = [];
  for (let y = 0; y < height; y++) {
    lines.push(y % 5);
    for (let x = 0; x < width * 3; x++) {
      const [a, b, c] = [at(x - back, y), at(x, y - 1), at(x - back, y - 1)];
      lines.push((at(x, y) - [0, a, b, Math.floor((a + b) / 2), nearest(a, b, c)][y % 5] + 256) % 256);
    }
  }
  const { rgba } = decodePng(rawPng(width, height, 8, 2, lines));
  assert.deepEqual([...rgba].filter((_, i) => i % 4 !== 3), plain);
});
test('low bit grey is stretched to the full range', () => {
  const { rgba } = decodePng(rawPng(4, 1, 2, 0, [0, 0b00011011]));
  assert.deepEqual([0, 4, 8, 12].map((i) => rgba[i]), [0, 85, 170, 255]);
});
test('palette, low bit depth, 16 bit and colour key are decoded', () => {
  const indexed = decodePng(rawPng(3, 1, 2, 3, [0, 0b00011000], [['PLTE', [1, 2, 3, 4, 5, 6, 7, 8, 9]], ['tRNS', [255, 0]]]));
  assert.deepEqual([...indexed.rgba], [1, 2, 3, 255, 4, 5, 6, 0, 7, 8, 9, 255]);
  const wide = decodePng(rawPng(2, 1, 16, 0, [0, 1, 0, 1, 1], [['tRNS', [1, 0]]]));
  assert.deepEqual([...wide.rgba], [1, 1, 1, 0, 1, 1, 1, 255]);
  assert.deepEqual([...decodePng(rawPng(1, 1, 8, 2, [0, 9, 8, 7])).rgba], [9, 8, 7, 255]);
  assert.deepEqual([...decodePng(rawPng(1, 1, 8, 4, [0, 9, 8])).rgba], [9, 9, 9, 8]);
});
test('broken files are refused with a reason', () => {
  const good = encodePng(image([[RED]]));
  const flipped = Buffer.from(good);
  flipped[45] ^= 1;
  assert.throws(() => decodePng(Buffer.from('hello')), /not a PNG/);
  assert.throws(() => decodePng(Buffer.from('version https://git-lfs.github.com/spec/v1\n')), /git lfs pull/);
  assert.throws(() => decodePng(good.subarray(0, 50)), /truncated|missing/);
  assert.throws(() => decodePng(flipped), /checksum/);
  assert.throws(() => decodePng(rawPng(2, 2, 8, 0, [0, 1, 2])), /damaged PNG.*amount/);
  assert.throws(() => decodePng(rawPng(2, 2, 8, 0, Array(40).fill(0))), /damaged PNG/, 'too much data');
  assert.throws(() => decodePng(rawPng(1, 1, 8, 2, [0, 9, 8, 7], [['tRNS', [0, 1]]])), /damaged PNG: bad tRNS/);
  for (const missing of [5, 12]) assert.throws(() => decodePng(good.subarray(0, good.length - missing)), /truncated/, `${missing} bytes missing`);
  const header = (change) => {
    const file = rawPng(1, 1, 8, 0, [0, 1]);
    change(file);
    file.writeUInt32BE(crc32(file.subarray(12, 29)), 29);
    return file;
  };
  assert.throws(() => decodePng(header((b) => { b[28] = 1; })), /interlaced/);
  assert.throws(() => decodePng(header((b) => b.writeUInt32BE(100_000, 16) && b.writeUInt32BE(100_000, 20))), /size 100000x100000/);
});
test('asset rules find the usual mistakes', () => {
  const art = [[RED, GREY, CLEAR], [GREY, RED, RED], [RED, RED, GREY]];
  const facts = inspect(image(art));
  assert.deepEqual([facts.colors, facts.clear, facts.soft, facts.scale], [3, 1, 0, 1]);
  assert.deepEqual(assetProblems(facts, { size: '3x3', alpha: true, maxColors: 3, pixelArt: true }), []);
  assert.match(assetProblems(facts, { size: '16x16' })[0], /expected 16x16/);
  assert.match(assetProblems(facts, { maxColors: 2 })[0], /3 colours/);
  assert.match(assetProblems(inspect(image([[RED, GREY]])), { alpha: true })[0], /no transparent pixel/);
  assert.match(assetProblems({ ...facts, hasAlpha: false }, { alpha: true })[0], /no alpha/);
  assert.match(assetProblems(inspect(image(enlarge(art, 4))), { pixelArt: true })[0], /enlarged 4x, save it at 3x3/);
  const blocky = inspect(image(enlarge([[RED, GREY], [GREY, RED]], 8)));
  assert.deepEqual(assetProblems(blocky, { size: '16x16', pixelArt: true }), [], 'coarse art of the requested size is fine');
  assert.match(assetProblems(inspect(image([[RED, [200, 30, 30, 90]]])), { pixelArt: true })[0], /half-transparent/);
  const faint = inspect(image([[RED, [200, 30, 30, 1]]]));
  assert.deepEqual([faint.clear, faint.soft], [0, 1], 'a barely visible pixel is not transparent');
  assert.equal(inspect(image([[RED, RED], [RED, RED]])).scale, 1, 'one flat colour is not an enlarged image');
  assert.equal(inspect(image([[[9, 9, 9, 0], [1, 1, 1, 0]]])).colors, 1, 'hidden colours do not count');
});
test('contact sheet enlarges by whole steps and shows transparency', () => {
  const sheet = contactSheet([image([[RED, CLEAR]]), image([[GREY]])], { columns: 2, cell: 16, padding: 2 });
  assert.deepEqual([sheet.width, sheet.height], [38, 20]);
  const at = (x, y) => [...sheet.rgba.subarray((y * sheet.width + x) * 4, (y * sheet.width + x) * 4 + 3)];
  assert.deepEqual(at(2, 8), [200, 30, 30]);
  assert.ok([201, 238].includes(at(12, 8)[0]), 'checkerboard behind the clear half');
  assert.deepEqual(at(25, 8), [90, 90, 90]);
});
test('contact sheet keeps proportions', () => {
  const pixel = (sheet, x, y) => [...sheet.rgba.subarray((y * sheet.width + x) * 4, (y * sheet.width + x) * 4 + 3)];
  // 3x1 in a 16 cell: whole step 5, so 15x5 pixels starting at 0,5.
  const sheet = contactSheet([image([[RED, GREY, RED]])], { columns: 1, cell: 16, padding: 0 });
  assert.deepEqual([pixel(sheet, 4, 5), pixel(sheet, 5, 9), pixel(sheet, 14, 7)], [RED, GREY, RED].map((c) => c.slice(0, 3)));
  for (const [x, y] of [[4, 4], [4, 10], [15, 7]]) assert.ok([201, 238].includes(pixel(sheet, x, y)[0]), `${x},${y} is background`);
  assert.throws(() => contactSheet(Array(64).fill(image([[RED]])), { columns: 64, cell: 1024 }), /sheet would be/);
});
test('command line reports pass and fail', () => {
  const dir = mkdtempSync(join(tmpdir(), 'assets-'));
  try {
    const file = join(dir, 'a.png');
    writeFileSync(file, encodePng(image([[RED, CLEAR]])));
    const run = (...args) => spawnSync(process.execPath, [join(ROOT, 'tools/assets.mjs'), ...args], { encoding: 'utf8' });
    const sheet = join(dir, 'new', 'sheet.png');
    assert.equal(run('check', file, '--size', '2x1', '--alpha', '--pixel-art').status, 0);
    assert.equal(run('sheet', file, '--out', sheet).status, 0);
    assert.equal(run('check', sheet).status, 0);
    mkdirSync(join(dir, 'taken'));
    assert.equal(run('check', join(dir, '*.png')).status, 0, 'the script expands * itself');
    for (const bad of [['sheet', file, '--out', join(dir, 'taken')], ['sheet', file, '--out', join(file, 'x.png')], ['sheet', file, '--out', ''],
      ['check', file, '--size', ''], ['check', join(dir, 'none-*.png')], ['check', file, join(dir, 'none-*.png')], ['check', file, '--size', '9x9'], ['check', join(dir, 'missing.png')], ['check'], ['check', file, '--max-colours', '4'], ['check', file, '--max-colors', 'x'], ['check', file, '--size', '9']]) {
      const r = run(...bad);
      assert.equal(r.status, 1, bad.join(' '));
      assert.match(r.stdout, /RESULT: FAIL/, bad.join(' '));
      assert.equal(r.stderr, '', 'no raw stack trace');
    }
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
test('crop takes the asked part and enlarges it without new colours', () => {
  const source = image([[RED, GREY, CLEAR], [GREY, RED, [1, 2, 3, 128]]]);
  const part = crop(source, { x: 1, y: 0, width: 2, height: 2 }, 3);
  assert.deepEqual([part.width, part.height], [6, 6]);
  const at = (x, y) => [...part.rgba.subarray((y * 6 + x) * 4, (y * 6 + x) * 4 + 4)];
  assert.deepEqual([at(0, 0), at(2, 2), at(3, 0), at(0, 3), at(5, 5)], [GREY, GREY, CLEAR, RED, [1, 2, 3, 128]]);
  assert.deepEqual([...crop(source, { x: 0, y: 1, width: 1, height: 1 }).rgba], GREY);
  assert.throws(() => crop(source, { x: 0, y: 0, width: 3, height: 2 }, 5000), /crop would be 15000x10000/);
});
test('an area must lie inside the image', () => {
  const size = { width: 30, height: 20 };
  assert.deepEqual(parseArea(undefined, size), { x: 0, y: 0, width: 30, height: 20 });
  assert.deepEqual(parseArea('10,5,20,15', size), { x: 10, y: 5, width: 20, height: 15 });
  for (const text of ['11,5,20,15', '10,6,20,15', '30,0,1,1', '0,20,1,1']) assert.throws(() => parseArea(text, size), /does not fit/, text);
  for (const text of ['', '1,2,3', '-1,0,2,2', '0,0,0,5', '0,0,5,0', '0,0,1.5,2', '0,0,5,5,5', 'a,b,c,d']) assert.throws(() => parseArea(text, size), /must look like/, text);
});
test('colour and brightness are measured only inside the area', () => {
  const [white, black, red, green, blue] = [[255, 255, 255, 255], [0, 0, 0, 255], [255, 0, 0, 255], [0, 255, 0, 255], [0, 0, 255, 255]];
  const source = image([[white, black, red], [green, blue, CLEAR]]);
  const of = (x, y, width = 1, height = 1) => measure(source, { x, y, width, height });
  const near = (value, wanted) => assert.ok(Math.abs(value - wanted) < 1e-9, `${value} is not ${wanted}`);
  const half = of(0, 0, 2, 1);
  assert.deepEqual(half.color, [128, 128, 128]);
  near(half.brightness, 0.5);
  near(half.darkest, 0);
  near(half.brightest, 1);
  near(of(2, 0).brightness, 0.2126);
  near(of(0, 1).brightness, 0.7152);
  near(of(1, 1).brightness, 0.0722);
  assert.deepEqual(of(2, 0, 1, 2).color, [255, 0, 0], 'a transparent pixel does not darken the average');
  near(of(2, 0, 1, 2).darkest, 0.2126);
  assert.throws(() => of(2, 1), /fully transparent/);
  const mixed = measure(image([[[200, 0, 0, 255], [0, 60, 0, 85]]]), { x: 0, y: 0, width: 2, height: 1 });
  assert.deepEqual(mixed.color, [150, 15, 0], 'a faint pixel counts less');
});
test('crop and measure work from the command line', () => {
  const dir = mkdtempSync(join(tmpdir(), 'assets-'));
  try {
    const file = join(dir, 'a.png');
    writeFileSync(file, encodePng(image([[RED, GREY], [GREY, [255, 255, 255, 255]]])));
    const run = (...args) => spawnSync(process.execPath, [join(ROOT, 'tools/assets.mjs'), ...args], { cwd: dir, encoding: 'utf8' });
    const out = join(dir, 'new', 'part.png');
    const size = (path) => { const { width, height } = decodePng(readFileSync(path)); return [width, height]; };
    assert.equal(run('crop', file, '--area', '1,0,1,2', '--zoom', '4', '--out', out).status, 0);
    const part = decodePng(readFileSync(out));
    assert.deepEqual([part.width, part.height, [...part.rgba.subarray(0, 4)]], [4, 8, GREY]);
    assert.equal(run('crop', file, '--area', '0,0,2,1').status, 0);
    assert.deepEqual(size(join(dir, '.qa/crop.png')), [8, 4], 'enlarged 4 times into .qa unless told otherwise');
    assert.equal(run('sheet', file).status, 0);
    assert.deepEqual(size(join(dir, '.qa/sheet.png')), [216, 216]);
    assert.equal(run('sheet', file, file, file, '--columns', '2', '--cell', '20').status, 0);
    assert.deepEqual(size(join(dir, '.qa/sheet.png')), [76, 76]);
    const uneven = join(dir, 'uneven.png');
    writeFileSync(uneven, encodePng(image([[[0, 0, 0, 255], [6, 40, 200, 255]]])));
    assert.match(run('measure', uneven).stdout, /colour=#031464 brightness=0\.087 \(0\.000-0\.174\)/);
    assert.match(run('measure', file, '--area', '1,1,1,1').stdout, /area=1,1,1,1 colour=#ffffff brightness=1\.000 \(1\.000-1\.000\)\s+RESULT: PASS/);
    assert.match(run('measure', file, file).stdout, /(area=0,0,2,2 [^\n]+\s+[^\n]*){2}RESULT: PASS/);
    for (const [bad, why] of [[['crop', file], /needs one file and --area/], [['crop', file, file, '--area', '0,0,1,1'], /needs one file/], [['crop', file, '--area', '1,1,2,2', '--out', out], /does not fit/],
      [['crop', file, '--area', '0,0,1,1', '--zoom', '0'], /--zoom/], [['crop', file, '--area', '0,0,1,1', '--out', dir], /cannot write the crop/], [['measure', file, '--zoom', '2'], /measure does not use --zoom/],
      [['measure', file, '--area', '9,9,1,1'], /does not fit/], [['measure', join(dir, 'missing.png')], /missing/], [['check', file, '--area', '0,0,1,1'], /check does not use --area/], [['sheet', file, '--zoom', '2'], /sheet does not use --zoom/]]) {
      const r = run(...bad);
      assert.equal(r.status, 1, bad.join(' '));
      assert.match(r.stdout, /RESULT: FAIL/, bad.join(' '));
      assert.match(r.stdout, why, bad.join(' '));
      assert.equal(r.stderr, '', 'no raw stack trace');
    }
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
