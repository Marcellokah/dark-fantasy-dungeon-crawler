// Pure part of tools/perf.mjs: reading the measurement and judging it.

/** scenes: what was asked for. maxGpu: highest allowed p95 in milliseconds, or undefined. */
export function perfResult(out, { scenes, maxGpu }) {
  const rows = [...out.matchAll(/^PERF (\S+) (\d+) ([\d.]+) ([\d.]+) (\d+)\s*$/gm)]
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
