import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { crc32, deflateSync } from 'node:zlib';
import { assetProblems, contactSheet, inspect } from '../lib/assets.mjs';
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
  assert.throws(() => decodePng(rawPng(2, 2, 8, 0, [0, 1, 2])), /amount/);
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
  assert.match(assetProblems(inspect(image([[RED, [200, 30, 30, 90]]])), { pixelArt: true })[0], /half-transparent/);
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
    for (const bad of [['check', file, '--size', '9x9'], ['check', join(dir, 'missing.png')], ['check'], ['check', file, '--max-colours', '4'], ['check', file, '--max-colors', 'x'], ['check', file, '--size', '9']]) {
      const r = run(...bad);
      assert.equal(r.status, 1, bad.join(' '));
      assert.match(r.stdout, /RESULT: FAIL/);
    }
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
