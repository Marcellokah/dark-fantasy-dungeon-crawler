// Pure parts of tools/mutate.mjs: reading the list, breaking a file, judging the test run.

/** The problems of a list, empty when it can run. */
export function listProblems(list) {
  if (!Array.isArray(list) || !list.length) return ['the list must be a JSON array with at least one entry'];
  const problems = [];
  const names = new Set();
  list.forEach((m, i) => {
    const at = m?.name || `entry ${i + 1}`;
    if (!m?.name) problems.push(`${at}: name is missing`);
    else if (names.has(m.name)) problems.push(`${at}: the name is used twice`);
    names.add(m?.name);
    if (!Array.isArray(m?.edits) || !m.edits.length) { problems.push(`${at}: edits is missing`); return; }
    for (const e of m.edits) {
      if (!e || typeof e !== 'object') { problems.push(`${at}: an edit must be an object`); continue; }
      if (typeof e.file !== 'string' || !e.file.startsWith('game/') || /(^|[\\/])\.\.([\\/]|$)/.test(e.file)) problems.push(`${at}: file must be inside game/`);
      if (typeof e.find !== 'string' || !e.find || typeof e.replace !== 'string') problems.push(`${at}: find and replace must be texts`);
      else if (e.find === e.replace) problems.push(`${at}: replace is the same as find`);
    }
    if (m.suite !== undefined && !/^res:\/\/tests(\/|$)/.test(m.suite)) problems.push(`${at}: suite must start with res://tests`);
  });
  return problems;
}

/** The broken text. Throws when find is not there exactly once, so the wrong place is never broken. */
export function breakText(text, { file, find, replace }) {
  const count = text.split(find).length - 1;
  if (count !== 1) throw new Error(`${file}: find occurs ${count} times, it must occur once`);
  return text.replace(find, () => replace);
}

/** CAUGHT only when a test really failed: code that does not load proves nothing about the tests. */
export function judge({ code, out }) {
  if (/Parse Error:|Compile Error:|Failed to load script/.test(out)) return { verdict: 'INVALID', detail: 'the broken code does not load' };
  if (/did not finish/.test(out)) return { verdict: 'INVALID', detail: 'the tests did not finish' };
  const sum = out.match(/^tests: (\d+) in .*errors: (\d+), failures: (\d+)/m);
  if (!sum || sum[1] === '0') return { verdict: 'INVALID', detail: 'no test ran' };
  if (code === 0) return { verdict: 'SURVIVED', detail: 'every test passed' };
  const failed = [...new Set([...out.matchAll(/> (test_\w+)[^\n]*FAILED/g)].map((m) => m[1]))];
  if (Number(sum[2]) + Number(sum[3]) > 0) return { verdict: 'CAUGHT', detail: failed.join(', ') || 'a test failed' };
  const reason = out.match(/^RESULT: FAIL - (.*)$/m)?.[1] ?? '';
  return { verdict: 'CAUGHT', detail: reason };
}
