import { MAX_PIXELS } from './png.mjs';

/** Facts about an image that decide whether it is usable. Invisible pixels count as one colour. */
export function inspect({ width, height, hasAlpha, rgba }) {
  const colors = new Set();
  let clear = 0;
  let soft = 0;
  const pixels = new Uint32Array(width * height);
  for (let i = 0; i < pixels.length; i++) {
    const alpha = rgba[i * 4 + 3];
    pixels[i] = alpha ? rgba.readUInt32BE(i * 4) : 0;
    colors.add(pixels[i]);
    if (!alpha) clear++;
    else if (alpha < 255) soft++;
  }
  return { width, height, hasAlpha, colors: colors.size, clear, soft, scale: pixelScale(pixels, width, height) };
}

/** 4 when every drawn pixel is a 4x4 block, so the file is an enlarged copy. 1 for real size. */
function pixelScale(pixels, width, height) {
  let scale = gcd(width, height);
  let edges = false;
  for (let y = 0; y < height && scale > 1; y++) {
    for (let x = 0; x < width && scale > 1; x++) {
      const pixel = pixels[y * width + x];
      if (x && pixel !== pixels[y * width + x - 1]) { scale = gcd(scale, x); edges = true; }
      if (y && pixel !== pixels[(y - 1) * width + x]) { scale = gcd(scale, y); edges = true; }
    }
  }
  return edges ? scale : 1;
}
const gcd = (a, b) => (b ? gcd(b, a % b) : a);

export function assetProblems(facts, { size, alpha, maxColors, pixelArt } = {}) {
  const problems = [];
  if (size && size !== `${facts.width}x${facts.height}`) problems.push(`size is ${facts.width}x${facts.height}, expected ${size}`);
  if (alpha && !facts.hasAlpha) problems.push('no alpha channel');
  else if (alpha && !facts.clear) problems.push('no transparent pixel, the background is probably painted in');
  if (maxColors && facts.colors > maxColors) problems.push(`${facts.colors} colours, at most ${maxColors} allowed`);
  // Coarse art looks the same as an enlarged file. A matching --size settles it.
  if (pixelArt && !size && facts.scale > 1) problems.push(`enlarged ${facts.scale}x, save it at ${facts.width / facts.scale}x${facts.height / facts.scale}`);
  if (pixelArt && facts.soft) problems.push(`${facts.soft} half-transparent pixels, edges must be hard`);
  return problems;
}

/** Nearest-neighbour previews over a checkerboard, left to right, top to bottom. */
export function contactSheet(images, { columns = 4, cell = 192, padding = 12 } = {}) {
  const step = cell + padding;
  const width = Math.min(columns, images.length) * step + padding;
  const height = Math.ceil(images.length / columns) * step + padding;
  if (width * height > MAX_PIXELS) throw new Error(`the sheet would be ${width}x${height}, use a smaller --cell or fewer files`);
  const rgba = Buffer.alloc(width * height * 4, Buffer.from([32, 33, 36, 255]));
  images.forEach((image, index) => {
    const left = padding + (index % columns) * step;
    const top = padding + Math.floor(index / columns) * step;
    const fit = Math.min(cell / image.width, cell / image.height);
    const scale = fit >= 1 ? Math.floor(fit) : fit;
    const w = Math.max(1, Math.floor(image.width * scale));
    const h = Math.max(1, Math.floor(image.height * scale));
    const x0 = (cell - w) >> 1;
    const y0 = (cell - h) >> 1;
    for (let y = 0; y < cell; y++) {
      for (let x = 0; x < cell; x++) {
        const back = ((x >> 3) + (y >> 3)) % 2 ? 238 : 201;
        const inside = x >= x0 && x < x0 + w && y >= y0 && y < y0 + h;
        const from = inside ? (Math.floor((y - y0) * image.height / h) * image.width + Math.floor((x - x0) * image.width / w)) * 4 : 0;
        const a = inside ? image.rgba[from + 3] / 255 : 0;
        const to = ((top + y) * width + left + x) * 4;
        for (let i = 0; i < 3; i++) rgba[to + i] = Math.round(image.rgba[from + i] * a + back * (1 - a));
      }
    }
  });
  return { width, height, rgba };
}

/** "x,y,width,height" in pixels to an area inside the image. Without text the whole image. */
export function parseArea(text, { width, height }) {
  if (text === undefined) return { x: 0, y: 0, width, height };
  if (!/^\d+,\d+,[1-9]\d*,[1-9]\d*$/.test(text)) throw new Error('--area must look like 100,50,320,180 (x,y,width,height)');
  const [x, y, w, h] = text.split(',').map(Number);
  if (x + w > width || y + h > height) throw new Error(`area ${text} does not fit in the ${width}x${height} image`);
  return { x, y, width: w, height: h };
}

/** Part of an image, every pixel repeated zoom times in both directions, so nothing is blurred. */
export function crop(image, area, zoom = 1) {
  const width = area.width * zoom;
  const height = area.height * zoom;
  if (width * height > MAX_PIXELS) throw new Error(`the crop would be ${width}x${height}, use a smaller --zoom or --area`);
  const rgba = Buffer.alloc(width * height * 4);
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      const from = ((area.y + Math.floor(y / zoom)) * image.width + area.x + Math.floor(x / zoom)) * 4;
      image.rgba.copy(rgba, (y * width + x) * 4, from, from + 4);
    }
  }
  return { width, height, rgba };
}

/**
 * Average colour and brightness of an area. Brightness is 0-1 on the values stored in the file
 * (Rec. 709 weights), so numbers of two screenshots can be compared. Transparent pixels count by their alpha.
 */
export function measure(image, area) {
  const sum = [0, 0, 0];
  let weight = 0;
  let darkest = 1;
  let brightest = 0;
  for (let y = area.y; y < area.y + area.height; y++) {
    for (let x = area.x; x < area.x + area.width; x++) {
      const at = (y * image.width + x) * 4;
      const alpha = image.rgba[at + 3] / 255;
      if (!alpha) continue;
      const pixel = [0, 1, 2].map((i) => image.rgba[at + i]);
      pixel.forEach((value, i) => { sum[i] += value * alpha; });
      weight += alpha;
      darkest = Math.min(darkest, brightness(pixel));
      brightest = Math.max(brightest, brightness(pixel));
    }
  }
  if (!weight) throw new Error('the area is fully transparent');
  const color = sum.map((value) => value / weight);
  return { color: color.map(Math.round), brightness: brightness(color), darkest, brightest };
}
const brightness = ([r, g, b]) => (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255;
