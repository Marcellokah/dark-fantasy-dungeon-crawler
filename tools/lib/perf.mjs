// Pure part of tools/perf.mjs: reading the measurement and judging it.

/** The switches as an object; those in `many` may come several times and give a list. Throws on anything unknown, repeated or without a value, so nothing is skipped silently. */
export function readSwitches(argv, known, many = []) {
  const out = Object.fromEntries(many.map((name) => [name, []]));
  for (let i = 0; i < argv.length; i += 2) {
    const name = argv[i].replace(/^--/, '');
    if (!argv[i].startsWith('--') || ![...known, ...many].includes(name)) throw new Error(`unknown: ${argv[i]}`);
    if (!many.includes(name) && name in out) throw new Error(`--${name} is given twice`);
    if (!argv[i + 1]?.trim() || argv[i + 1].startsWith('--')) throw new Error(`--${name} has no value`);
    if (many.includes(name)) out[name].push(argv[i + 1]);
    else out[name] = argv[i + 1];
  }
  return out;
}

/** scenes: what was asked for. maxGpu: highest allowed p95 in milliseconds, or undefined. */
export function perfResult(out, { scenes, maxGpu }) {
  const rows = [...out.matchAll(/^PERF (.+) (\d+) ([\d.]+) ([\d.]+) (\d+)\s*$/gm)]
    .map(([, scene, load, median, p95, fps]) => ({ scene, load: Number(load), median: Number(median), p95: Number(p95), fps: Number(fps) }));
  const problems = [];
  for (const scene of scenes) if (!rows.some((r) => r.scene === scene)) problems.push(`${scene} was not measured`);
  for (const r of rows) {
    if (r.median === 0) problems.push(`${r.scene}: the graphics card reported no time`);
    if (maxGpu !== undefined && r.p95 > maxGpu) problems.push(`${r.scene}: p95 is ${r.p95.toFixed(2)} ms, the limit is ${maxGpu} ms`);
  }
  if (/^(SCRIPT |USER )?ERROR:/m.test(out)) problems.push('runtime errors');
  return { rows, problems };
}
