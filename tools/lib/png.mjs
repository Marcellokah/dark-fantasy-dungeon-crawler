import { crc32, deflateSync, inflateSync } from 'node:zlib';

const SIGNATURE = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
const CHANNELS = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 };
const DEPTHS = { 0: [1, 2, 4, 8, 16], 2: [8, 16], 3: [1, 2, 4, 8], 4: [8, 16], 6: [8, 16] };
export const MAX_PIXELS = 64_000_000;

/** PNG bytes to { width, height, hasAlpha, rgba }. 16 bit channels keep their high byte. */
export function decodePng(bytes) {
  if (bytes.subarray(0, 24).toString('latin1').startsWith('version https://git-lfs')) throw new Error('Git LFS pointer, run: git lfs pull');
  if (!bytes.subarray(0, 8).equals(SIGNATURE)) throw new Error('not a PNG file');
  let header, palette, transparency;
  const data = [];
  let ended = false;
  for (let at = 8; at + 12 <= bytes.length;) {
    const size = bytes.readUInt32BE(at);
    const type = bytes.toString('latin1', at + 4, at + 8);
    const body = bytes.subarray(at + 8, at + 8 + size);
    if (body.length !== size || at + 12 + size > bytes.length) throw new Error('truncated PNG');
    if (crc32(bytes.subarray(at + 4, at + 8 + size)) !== bytes.readUInt32BE(at + 8 + size)) throw new Error(`damaged PNG: bad checksum in ${type}`);
    if (type === 'IHDR') header = body;
    else if (type === 'PLTE') palette = body;
    else if (type === 'tRNS') transparency = body;
    else if (type === 'IDAT') data.push(body);
    else if (type === 'IEND') { ended = true; break; }
    at += 12 + size;
  }
  if (!ended) throw new Error('truncated PNG');
  if (header?.length !== 13 || !data.length) throw new Error('damaged PNG: missing header or image data');
  const width = header.readUInt32BE(0);
  const height = header.readUInt32BE(4);
  const [depth, color, , , interlace] = header.subarray(8);
  if (!DEPTHS[color]?.includes(depth)) throw new Error('unsupported PNG colour format');
  if (interlace) throw new Error('interlaced PNG is not supported, save it without interlacing');
  if (!width || !height || width * height > MAX_PIXELS) throw new Error(`unsupported PNG size ${width}x${height}`);
  if (color === 3 && !palette) throw new Error('damaged PNG: missing palette');

  if (transparency && ({ 0: 2, 2: 6 }[color] ?? transparency.length) !== transparency.length) throw new Error('damaged PNG: bad tRNS');

  const channels = CHANNELS[color];
  const stride = Math.ceil(width * channels * depth / 8);
  const back = Math.max(1, channels * depth / 8);
  let raw;
  try {
    raw = inflateSync(Buffer.concat(data), { maxOutputLength: (stride + 1) * height + 1 });
  } catch (error) {
    throw new Error(`damaged PNG: image data cannot be unpacked (${error.code})`);
  }
  if (raw.length !== (stride + 1) * height) throw new Error('damaged PNG: wrong amount of image data');
  const lines = Buffer.alloc(stride * height);
  for (let y = 0; y < height; y++) {
    const filter = raw[y * (stride + 1)];
    if (filter > 4) throw new Error('damaged PNG: unknown filter');
    for (let x = 0; x < stride; x++) {
      const at = y * stride + x;
      const a = x >= back ? lines[at - back] : 0;
      const b = y ? lines[at - stride] : 0;
      const c = y && x >= back ? lines[at - stride - back] : 0;
      lines[at] = raw[y * (stride + 1) + 1 + x] + [0, a, b, (a + b) >> 1, filter === 4 ? paeth(a, b, c) : 0][filter];
    }
  }

  const sample = (x, y, channel) => {
    const i = x * channels + channel;
    if (depth >= 8) return lines[y * stride + i * depth / 8];
    return (lines[y * stride + (i * depth >> 3)] >> (8 - depth - (i * depth & 7))) & ((1 << depth) - 1);
  };
  const full = (x, y, channel) => (depth === 16 ? lines.readUInt16BE(y * stride + (x * channels + channel) * 2) : sample(x, y, channel));
  const rgba = Buffer.alloc(width * height * 4, 255);
  for (let y = 0, out = 0; y < height; y++) {
    for (let x = 0; x < width; x++, out += 4) {
      if (color === 3) {
        const index = sample(x, y, 0);
        if (index * 3 + 3 > palette.length) throw new Error('damaged PNG: colour outside the palette');
        palette.copy(rgba, out, index * 3, index * 3 + 3);
        rgba[out + 3] = transparency?.[index] ?? 255;
        continue;
      }
      const colors = color === 2 || color === 6 ? 3 : 1;
      for (let i = 0; i < 3; i++) {
        const value = sample(x, y, colors === 3 ? i : 0);
        rgba[out + i] = depth < 8 ? value * 255 / ((1 << depth) - 1) : value;
      }
      if (color >= 4) rgba[out + 3] = sample(x, y, colors);
      else if (transparency) {
        const clear = [...Array(colors).keys()].every((i) => full(x, y, i) === transparency.readUInt16BE(i * 2));
        if (clear) rgba[out + 3] = 0;
      }
    }
  }
  return { width, height, hasAlpha: color >= 4 || Boolean(transparency), rgba };
}

export function encodePng({ width, height, rgba }) {
  const header = Buffer.alloc(13);
  header.writeUInt32BE(width, 0);
  header.writeUInt32BE(height, 4);
  header.set([8, 6, 0, 0, 0], 8);
  const raw = Buffer.alloc((width * 4 + 1) * height);
  for (let y = 0; y < height; y++) rgba.copy(raw, y * (width * 4 + 1) + 1, y * width * 4, (y + 1) * width * 4);
  return Buffer.concat([SIGNATURE, chunk('IHDR', header), chunk('IDAT', deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]);
}

function chunk(type, body) {
  const out = Buffer.alloc(body.length + 12);
  out.writeUInt32BE(body.length, 0);
  out.write(type, 4, 'latin1');
  body.copy(out, 8);
  out.writeUInt32BE(crc32(out.subarray(4, 8 + body.length)), 8 + body.length);
  return out;
}

function paeth(a, b, c) {
  const pa = Math.abs(b - c);
  const pb = Math.abs(a - c);
  const pc = Math.abs(a + b - 2 * c);
  return pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
}
